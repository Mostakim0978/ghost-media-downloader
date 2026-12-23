import 'package:dio/dio.dart';
import 'package:video_player/video_player.dart';

VideoPlayerController? createLocalController(String localFilePath) => null;

Future<String?> bufferPreviewToTempFile({
  required String url,
  required String extension,
  required CancelToken cancelToken,
  required void Function(int receivedBytes, int? totalBytes) onProgress,
}) async =>
    null;

Future<void> deleteTempPreviewFile(String? path) async {}
