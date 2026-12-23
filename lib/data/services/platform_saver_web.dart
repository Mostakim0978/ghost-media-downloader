import 'dart:js_interop';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:share_plus/share_plus.dart';
import 'package:web/web.dart' as web;
import 'platform_saver.dart';

class WebPlatformSaver implements PlatformSaver {
  @override
  bool get supportsPauseResume => false;

  @override
  bool get supportsLocalFilePlayback => false;

  @override
  Future<String> getDownloadLocationLabel({String subfolder = 'GHOST'}) async {
    return 'Browser Default Downloads Folder';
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
    bool isAudio = false,
  }) async {
    final stopwatch = Stopwatch()..start();
    var lastBytes = 0;
    var lastMs = 0;

    final response = await dio.get<List<int>>(
      url,
      cancelToken: cancelToken,
      options: Options(
        responseType: ResponseType.bytes,
        followRedirects: true,
        validateStatus: (status) => status != null && status < 500,
      ),
      onReceiveProgress: (received, total) {
        final nowMs = stopwatch.elapsedMilliseconds;
        final deltaMs = nowMs - lastMs;
        double speed = 0;
        if (deltaMs >= 150) {
          speed = (received - lastBytes) / (deltaMs / 1000.0);
          lastBytes = received;
          lastMs = nowMs;
        }
        onProgress(
          DownloadProgressUpdate(
            downloadedBytes: received,
            totalBytes: total > 0 ? total : null,
            speedBytesPerSecond: speed,
            supportsResume: false,
          ),
        );
      },
    );

    final statusCode = response.statusCode ?? 0;
    if (statusCode >= 400) {
      throw DioException(
        requestOptions: response.requestOptions,
        response: response,
        message: 'Media stream returned HTTP $statusCode',
      );
    }

    final bytes = Uint8List.fromList(response.data ?? const <int>[]);
    if (bytes.isEmpty) {
      throw Exception('Received empty file from media stream.');
    }

    final contentType =
        response.headers.value('content-type') ?? 'application/octet-stream';
    final blob = web.Blob(
      <JSAny>[bytes.toJS].toJS,
      web.BlobPropertyBag(type: contentType),
    );
    final objectUrl = web.URL.createObjectURL(blob);
    final anchor = web.document.createElement('a') as web.HTMLAnchorElement
      ..href = objectUrl
      ..download = fileName
      ..style.display = 'none';
    web.document.body?.append(anchor);
    anchor.click();
    anchor.remove();
    // Revoke after browser registers the download
    Future<void>.delayed(const Duration(seconds: 5), () {
      web.URL.revokeObjectURL(objectUrl);
    });

    onProgress(
      DownloadProgressUpdate(
        downloadedBytes: bytes.length,
        totalBytes: bytes.length,
        speedBytesPerSecond: 0,
        supportsResume: false,
      ),
    );

    return DownloadSaveResult(
      localFilePath: null,
      finalBytes: bytes.length,
      supportsResume: false,
    );
  }

  @override
  Future<({bool saved, String? location, String? error})> saveExistingToGallery({
    required String localFilePath,
    required String fileName,
    required bool isAudio,
  }) async =>
      (saved: false, location: null, error: null);

  @override
  Future<void> deleteFile(String? path, {String? taskId}) async {
    // Web browsers manage saved files in the OS Downloads folder.
  }

  @override
  Future<bool> fileExists(String? path) async => false;

  @override
  Future<StorageUsageInfo> getStorageUsage({String subfolder = 'GHOST'}) async {
    return const StorageUsageInfo(
      locationLabel: 'Browser Default Downloads Folder',
      fileCount: 0,
      usedBytes: 0,
      supportsCustomLocation: false,
    );
  }

  @override
  Future<void> shareMedia({
    required String title,
    String? localFilePath,
    String? sourceUrl,
  }) async {
    final shareText = (sourceUrl != null && sourceUrl.isNotEmpty)
        ? '$title\n$sourceUrl'
        : title;
    await SharePlus.instance.share(
      ShareParams(text: shareText, subject: title),
    );
  }
}

PlatformSaver createSaver() => WebPlatformSaver();
