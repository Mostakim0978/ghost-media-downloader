import 'package:dio/dio.dart';
import 'package:video_player/video_player.dart';

import 'video_controller_factory_io.dart'
    if (dart.library.js_interop) 'video_controller_factory_web.dart' as impl;

VideoPlayerController? createLocalVideoController(String localFilePath) =>
    impl.createLocalController(localFilePath);

/// Streams a network media URL to a local temporary preview file on mobile
/// when direct ExoPlayer/AVPlayer streaming fails (e.g. chunked proxy streams
/// without Content-Length). Returns the temp file path, or null on Web.
Future<String?> bufferPreviewToTempFile({
  required String url,
  required String extension,
  required CancelToken cancelToken,
  required void Function(int receivedBytes, int? totalBytes) onProgress,
}) =>
    impl.bufferPreviewToTempFile(
      url: url,
      extension: extension,
      cancelToken: cancelToken,
      onProgress: onProgress,
    );

Future<void> deleteTempPreviewFile(String? path) =>
    impl.deleteTempPreviewFile(path);
