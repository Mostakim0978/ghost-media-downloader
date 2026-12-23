import 'package:dio/dio.dart';

import 'platform_saver_io.dart'
    if (dart.library.js_interop) 'platform_saver_web.dart' as impl;

class DownloadProgressUpdate {
  final int downloadedBytes;
  final int? totalBytes;
  final double speedBytesPerSecond;
  final bool supportsResume;

  const DownloadProgressUpdate({
    required this.downloadedBytes,
    required this.totalBytes,
    required this.speedBytesPerSecond,
    required this.supportsResume,
  });
}

class DownloadSaveResult {
  final String? localFilePath;
  final int finalBytes;
  final bool supportsResume;

  const DownloadSaveResult({
    required this.localFilePath,
    required this.finalBytes,
    required this.supportsResume,
  });
}

class StorageUsageInfo {
  final String locationLabel;
  final int fileCount;
  final int usedBytes;
  final bool supportsCustomLocation;

  const StorageUsageInfo({
    required this.locationLabel,
    required this.fileCount,
    required this.usedBytes,
    required this.supportsCustomLocation,
  });
}

abstract class PlatformSaver {
  bool get supportsPauseResume;
  bool get supportsLocalFilePlayback;

  Future<String> getDownloadLocationLabel({String subfolder = 'GHOST'});

  Future<DownloadSaveResult> downloadStream({
    required Dio dio,
    required String url,
    required String fileName,
    required String taskId,
    required CancelToken cancelToken,
    required void Function(DownloadProgressUpdate update) onProgress,
    String subfolder = 'GHOST',
    bool tryResume = false,
  });

  Future<void> deleteFile(String? path, {String? taskId});

  Future<bool> fileExists(String? path);

  Future<StorageUsageInfo> getStorageUsage({String subfolder = 'GHOST'});

  Future<void> shareMedia({
    required String title,
    String? localFilePath,
    String? sourceUrl,
  });
}

PlatformSaver createPlatformSaver() => impl.createSaver();
