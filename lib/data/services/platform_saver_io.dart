import 'dart:async';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';
import 'platform_saver.dart';

class IoPlatformSaver implements PlatformSaver {
  @override
  bool get supportsPauseResume => true;

  @override
  bool get supportsLocalFilePlayback => true;

  Future<Directory> _resolveDownloadDirectory({String subfolder = 'GHOST'}) async {
    final safeFolder = subfolder.trim().isEmpty
        ? 'GHOST'
        : subfolder.replaceAll(RegExp(r'[^a-zA-Z0-9_\-]'), '_');

    if (Platform.isAndroid) {
      // Request storage permission gracefully where applicable (Android <= 12).
      try {
        await Permission.storage.request();
      } catch (_) {}

      // Try public Downloads/<subfolder> first; fall back to app-scoped external storage on Android 11+ if restricted.
      final publicDownloads = Directory('/storage/emulated/0/Download/$safeFolder');
      try {
        if (!await publicDownloads.exists()) {
          await publicDownloads.create(recursive: true);
        }
        final probe = File('${publicDownloads.path}/.ghost_write_probe');
        await probe.writeAsString('ok');
        await probe.delete();
        return publicDownloads;
      } catch (_) {
        // Fallback to app external storage directory (always writable without special MANAGE_EXTERNAL_STORAGE).
        final ext = await getExternalStorageDirectory();
        if (ext != null) {
          final fallback = Directory('${ext.path}/$safeFolder');
          if (!await fallback.exists()) {
            await fallback.create(recursive: true);
          }
          return fallback;
        }
      }
    }

    // iOS & fallback: ApplicationDocumentsDirectory/<subfolder> (exposed in iOS Files app via Info.plist)
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}/$safeFolder');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  @override
  Future<String> getDownloadLocationLabel({String subfolder = 'GHOST'}) async {
    final dir = await _resolveDownloadDirectory(subfolder: subfolder);
    return dir.path;
  }

  @override
  Future<DownloadSaveResult> downloadStream({
    required Dio dio,
    required String url,
    required String fileName,
    required String taskId,
    required CancelToken cancelToken,
    required void Function(DownloadProgressUpdate update) onProgress,
    String subfolder = 'GHOST',
    bool tryResume = false,
  }) async {
    final dir = await _resolveDownloadDirectory(subfolder: subfolder);
    final partFile = File('${dir.path}/.$taskId.part');
    var existingBytes = 0;

    if (tryResume && await partFile.exists()) {
      existingBytes = await partFile.length();
    } else if (await partFile.exists()) {
      try {
        await partFile.delete();
      } catch (_) {}
    }

    final headers = <String, dynamic>{
      'User-Agent':
          'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Mobile Safari/537.36',
    };
    if (existingBytes > 0) {
      headers['Range'] = 'bytes=$existingBytes-';
    }

    final response = await dio.get<ResponseBody>(
      url,
      cancelToken: cancelToken,
      options: Options(
        responseType: ResponseType.stream,
        headers: headers,
        followRedirects: true,
        validateStatus: (status) => status != null && status < 500,
      ),
    );

    final statusCode = response.statusCode ?? 0;
    if (statusCode >= 400) {
      throw DioException(
        requestOptions: response.requestOptions,
        response: response,
        message: 'Media server returned HTTP $statusCode',
      );
    }

    final isPartial = statusCode == 206;
    final acceptRanges =
        (response.headers.value('accept-ranges') ?? '').toLowerCase();
    final contentLengthHeader =
        int.tryParse(response.headers.value('content-length') ?? '');
    final contentRange = response.headers.value('content-range');

    int? totalBytes;
    if (isPartial && contentRange != null) {
      final slashIdx = contentRange.lastIndexOf('/');
      if (slashIdx != -1) {
        totalBytes = int.tryParse(contentRange.substring(slashIdx + 1).trim());
      }
    }
    totalBytes ??= (contentLengthHeader != null && contentLengthHeader > 0)
        ? (isPartial ? existingBytes + contentLengthHeader : contentLengthHeader)
        : null;

    // Server genuinely supports resume if it honored 206 OR advertised bytes + known length.
    final serverSupportsResume = isPartial ||
        (acceptRanges.contains('bytes') && totalBytes != null && totalBytes > 0);

    final writeMode = isPartial ? FileMode.append : FileMode.write;
    var received = isPartial ? existingBytes : 0;

    final sink = partFile.openWrite(mode: writeMode);
    final stream = response.data?.stream;
    if (stream == null) {
      await sink.close();
      throw Exception('Empty media stream returned by server.');
    }

    final stopwatch = Stopwatch()..start();
    var bytesSinceTick = 0;
    var lastTickMs = 0;

    try {
      await for (final chunk in stream) {
        if (cancelToken.isCancelled) {
          throw DioException(
            requestOptions: response.requestOptions,
            type: DioExceptionType.cancel,
          );
        }
        sink.add(chunk);
        received += chunk.length;
        bytesSinceTick += chunk.length;

        final nowMs = stopwatch.elapsedMilliseconds;
        if (nowMs - lastTickMs >= 200) {
          final deltaSec = (nowMs - lastTickMs) / 1000.0;
          final speed = deltaSec > 0 ? bytesSinceTick / deltaSec : 0.0;
          bytesSinceTick = 0;
          lastTickMs = nowMs;

          onProgress(
            DownloadProgressUpdate(
              downloadedBytes: received,
              totalBytes: totalBytes,
              speedBytesPerSecond: speed,
              supportsResume: serverSupportsResume,
            ),
          );
        }
      }
      await sink.flush();
      await sink.close();
    } catch (e) {
      await sink.flush();
      await sink.close();
      rethrow;
    }

    // Finalize atomic rename to unique destination filename
    final finalFile = await _uniqueFile(dir, fileName);
    await partFile.rename(finalFile.path);
    final finalLen = await finalFile.length();

    onProgress(
      DownloadProgressUpdate(
        downloadedBytes: finalLen,
        totalBytes: finalLen,
        speedBytesPerSecond: 0,
        supportsResume: serverSupportsResume,
      ),
    );

    return DownloadSaveResult(
      localFilePath: finalFile.path,
      finalBytes: finalLen,
      supportsResume: serverSupportsResume,
    );
  }

  Future<File> _uniqueFile(Directory dir, String fileName) async {
    var candidate = File('${dir.path}/$fileName');
    if (!await candidate.exists()) return candidate;
    final dot = fileName.lastIndexOf('.');
    final base = dot > 0 ? fileName.substring(0, dot) : fileName;
    final ext = dot > 0 ? fileName.substring(dot) : '';
    var counter = 1;
    while (await candidate.exists()) {
      candidate = File('${dir.path}/$base ($counter)$ext');
      counter++;
    }
    return candidate;
  }

  @override
  Future<void> deleteFile(String? path, {String? taskId}) async {
    if (path != null && path.isNotEmpty) {
      final f = File(path);
      if (await f.exists()) {
        await f.delete();
      }
    }
    if (taskId != null && taskId.isNotEmpty) {
      try {
        final dir = await _resolveDownloadDirectory();
        final part = File('${dir.path}/.$taskId.part');
        if (await part.exists()) {
          await part.delete();
        }
      } catch (_) {}
    }
  }

  @override
  Future<bool> fileExists(String? path) async {
    if (path == null || path.isEmpty) return false;
    return File(path).exists();
  }

  @override
  Future<StorageUsageInfo> getStorageUsage({String subfolder = 'GHOST'}) async {
    final dir = await _resolveDownloadDirectory(subfolder: subfolder);
    var count = 0;
    var total = 0;
    if (await dir.exists()) {
      await for (final entity in dir.list(recursive: false, followLinks: false)) {
        if (entity is File && !entity.path.split('/').last.startsWith('.')) {
          count++;
          total += await entity.length();
        }
      }
    }
    return StorageUsageInfo(
      locationLabel: dir.path,
      fileCount: count,
      usedBytes: total,
      supportsCustomLocation: true,
    );
  }

  @override
  Future<void> shareMedia({
    required String title,
    String? localFilePath,
    String? sourceUrl,
  }) async {
    if (localFilePath != null && await File(localFilePath).exists()) {
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(localFilePath)],
          text: title,
          subject: title,
        ),
      );
      return;
    }
    if (sourceUrl != null && sourceUrl.isNotEmpty) {
      await SharePlus.instance.share(
        ShareParams(
          text: '$title\n$sourceUrl',
          subject: title,
        ),
      );
    }
  }
}

PlatformSaver createSaver() => IoPlatformSaver();
