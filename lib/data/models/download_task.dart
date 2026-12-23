import 'media_info.dart';

enum DownloadStatus {
  queued,
  downloading,
  paused,
  completed,
  failed,
  cancelled,
}

class DownloadTask {
  final String id;
  final String sourceUrl;
  final String mediaUrl;
  final String title;
  final String platform;
  final String? thumbnailUrl;
  final String quality;
  final String format;
  final MediaKind kind;
  final String fileName;
  final String? localFilePath;
  final DownloadStatus status;
  final int downloadedBytes;
  final int? totalBytes;
  final double speedBytesPerSecond;
  final bool supportsResume;
  final bool savedToGallery;
  final String? galleryLocation;
  final String? errorMessage;
  final DateTime createdAt;
  final DateTime? completedAt;

  const DownloadTask({
    required this.id,
    required this.sourceUrl,
    required this.mediaUrl,
    required this.title,
    required this.platform,
    this.thumbnailUrl,
    required this.quality,
    required this.format,
    required this.kind,
    required this.fileName,
    this.localFilePath,
    required this.status,
    this.downloadedBytes = 0,
    this.totalBytes,
    this.speedBytesPerSecond = 0,
    this.supportsResume = false,
    this.savedToGallery = false,
    this.galleryLocation,
    this.errorMessage,
    required this.createdAt,
    this.completedAt,
  });

  bool get isActive =>
      status == DownloadStatus.downloading || status == DownloadStatus.queued;

  bool get isAudio => kind == MediaKind.audio;

  /// Returns `0.0..1.0` when `totalBytes` is known; `null` for chunked streams.
  double? get progress {
    if (status == DownloadStatus.completed) return 1.0;
    if (totalBytes != null && totalBytes! > 0) {
      return (downloadedBytes / totalBytes!).clamp(0.0, 1.0);
    }
    return null;
  }

  DownloadTask copyWith({
    String? mediaUrl,
    String? localFilePath,
    DownloadStatus? status,
    int? downloadedBytes,
    int? totalBytes,
    bool clearTotalBytes = false,
    double? speedBytesPerSecond,
    bool? supportsResume,
    bool? savedToGallery,
    String? galleryLocation,
    String? errorMessage,
    bool clearError = false,
    DateTime? completedAt,
  }) {
    return DownloadTask(
      id: id,
      sourceUrl: sourceUrl,
      mediaUrl: mediaUrl ?? this.mediaUrl,
      title: title,
      platform: platform,
      thumbnailUrl: thumbnailUrl,
      quality: quality,
      format: format,
      kind: kind,
      fileName: fileName,
      localFilePath: localFilePath ?? this.localFilePath,
      status: status ?? this.status,
      downloadedBytes: downloadedBytes ?? this.downloadedBytes,
      totalBytes: clearTotalBytes ? null : (totalBytes ?? this.totalBytes),
      speedBytesPerSecond: speedBytesPerSecond ?? this.speedBytesPerSecond,
      supportsResume: supportsResume ?? this.supportsResume,
      savedToGallery: savedToGallery ?? this.savedToGallery,
      galleryLocation: galleryLocation ?? this.galleryLocation,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      createdAt: createdAt,
      completedAt: completedAt ?? this.completedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'sourceUrl': sourceUrl,
        'mediaUrl': mediaUrl,
        'title': title,
        'platform': platform,
        'thumbnailUrl': thumbnailUrl,
        'quality': quality,
        'format': format,
        'kind': kind.name,
        'fileName': fileName,
        'localFilePath': localFilePath,
        'status': status.name,
        'downloadedBytes': downloadedBytes,
        'totalBytes': totalBytes,
        'supportsResume': supportsResume,
        'savedToGallery': savedToGallery,
        'galleryLocation': galleryLocation,
        'errorMessage': errorMessage,
        'createdAt': createdAt.toIso8601String(),
        'completedAt': completedAt?.toIso8601String(),
      };

  factory DownloadTask.fromJson(Map<String, dynamic> json) {
    final parsedStatus = DownloadStatus.values.firstWhere(
      (s) => s.name == json['status'],
      orElse: () => DownloadStatus.failed,
    );
    final safeStatus = parsedStatus == DownloadStatus.downloading
        ? DownloadStatus.paused
        : parsedStatus;

    return DownloadTask(
      id: json['id']?.toString() ?? '',
      sourceUrl: json['sourceUrl']?.toString() ?? '',
      mediaUrl: json['mediaUrl']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Untitled',
      platform: json['platform']?.toString() ?? 'media',
      thumbnailUrl: json['thumbnailUrl']?.toString(),
      quality: json['quality']?.toString() ?? 'Original',
      format: json['format']?.toString() ?? 'mp4',
      kind: json['kind'] == 'audio' ? MediaKind.audio : MediaKind.video,
      fileName: json['fileName']?.toString() ?? 'ghost_media.mp4',
      localFilePath: json['localFilePath']?.toString(),
      status: safeStatus,
      downloadedBytes: (json['downloadedBytes'] as num?)?.toInt() ?? 0,
      totalBytes: (json['totalBytes'] as num?)?.toInt(),
      supportsResume: json['supportsResume'] == true,
      savedToGallery: json['savedToGallery'] == true,
      galleryLocation: json['galleryLocation']?.toString(),
      errorMessage: json['errorMessage']?.toString(),
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
      completedAt: DateTime.tryParse(json['completedAt']?.toString() ?? ''),
    );
  }
}
