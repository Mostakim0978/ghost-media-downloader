import 'dart:io';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';

VideoPlayerController? createLocalController(String localFilePath) {
  final file = File(localFilePath);
  if (!file.existsSync()) return null;
  return VideoPlayerController.file(file);
}

Future<String?> bufferPreviewToTempFile({
  required String url,
  required String extension,
  required CancelToken cancelToken,
  required void Function(int receivedBytes, int? totalBytes) onProgress,
}) async {
  final tempDir = await getTemporaryDirectory();
  final cleanExt = extension.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '');
  final ext = cleanExt.isEmpty ? 'mp4' : cleanExt.toLowerCase();
  final outFile = File(
    '${tempDir.path}/ghost_preview_${DateTime.now().millisecondsSinceEpoch}.$ext',
  );

  final dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(minutes: 3),
    ),
  );

  final response = await dio.get<ResponseBody>(
    url,
    cancelToken: cancelToken,
    options: Options(
      responseType: ResponseType.stream,
      followRedirects: true,
      headers: const {
        'User-Agent':
            'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Mobile Safari/537.36',
        'Accept': '*/*',
      },
      validateStatus: (s) => s != null && s < 500,
    ),
  );

  final code = response.statusCode ?? 0;
  if (code >= 400) {
    throw Exception('Media server returned HTTP $code.');
  }

  final totalHeader = int.tryParse(response.headers.value('content-length') ?? '');
  final total = (totalHeader != null && totalHeader > 0) ? totalHeader : null;
  final stream = response.data?.stream;
  if (stream == null) {
    throw Exception('Empty media stream returned by server.');
  }

  final sink = outFile.openWrite();
  var received = 0;
  var lastNotifyMs = 0;
  final sw = Stopwatch()..start();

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
      final nowMs = sw.elapsedMilliseconds;
      if (nowMs - lastNotifyMs >= 180) {
        lastNotifyMs = nowMs;
        onProgress(received, total);
      }
    }
    await sink.flush();
    await sink.close();
  } catch (e) {
    await sink.flush();
    await sink.close();
    if (await outFile.exists()) {
      try {
        await outFile.delete();
      } catch (_) {}
    }
    rethrow;
  }

  if (received < 1024) {
    if (await outFile.exists()) {
      await outFile.delete();
    }
    throw Exception(
      'The upstream API returned an empty or invalid media file ($received bytes). This post may be restricted or temporarily unavailable on the source platform.',
    );
  }

  onProgress(received, received);
  return outFile.path;
}

Future<void> deleteTempPreviewFile(String? path) async {
  if (path == null || path.isEmpty) return;
  try {
    final f = File(path);
    if (await f.exists()) {
      await f.delete();
    }
  } catch (_) {}
}
