import '../../core/utils/formatters.dart';

enum MediaKind { video, audio }

class MediaFormatItem {
  final String id;
  final String label;
  final String quality;
  final String format; // e.g. mp4, mp3, webm
  final MediaKind kind;
  final String downloadUrl;
  final int? fileSizeBytes;
  final String? mimeType;

  const MediaFormatItem({
    required this.id,
    required this.label,
    required this.quality,
    required this.format,
    required this.kind,
    required this.downloadUrl,
    this.fileSizeBytes,
    this.mimeType,
  });

  bool get isAudio => kind == MediaKind.audio;

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'quality': quality,
        'format': format,
        'kind': kind.name,
        'downloadUrl': downloadUrl,
        'fileSizeBytes': fileSizeBytes,
        'mimeType': mimeType,
      };

  factory MediaFormatItem.fromJson(Map<String, dynamic> json) {
    return MediaFormatItem(
      id: json['id']?.toString() ?? '',
      label: json['label']?.toString() ?? 'Source',
      quality: json['quality']?.toString() ?? 'Original',
      format: json['format']?.toString() ?? 'mp4',
      kind: json['kind'] == 'audio' ? MediaKind.audio : MediaKind.video,
      downloadUrl: json['downloadUrl']?.toString() ?? '',
      fileSizeBytes: json['fileSizeBytes'] is int
          ? json['fileSizeBytes'] as int
          : int.tryParse(json['fileSizeBytes']?.toString() ?? ''),
      mimeType: json['mimeType']?.toString(),
    );
  }
}

class MediaInfo {
  final String inputUrl;
  final String platform;
  final String title;
  final String? thumbnailUrl;
  final String? author;
  final Duration? duration;
  final List<MediaFormatItem> formats;
  final DateTime resolvedAt;

  const MediaInfo({
    required this.inputUrl,
    required this.platform,
    required this.title,
    this.thumbnailUrl,
    this.author,
    this.duration,
    required this.formats,
    required this.resolvedAt,
  });

  List<MediaFormatItem> get videoFormats =>
      formats.where((f) => f.kind == MediaKind.video).toList();

  List<MediaFormatItem> get audioFormats =>
      formats.where((f) => f.kind == MediaKind.audio).toList();

  MediaFormatItem? get primaryVideo =>
      videoFormats.isNotEmpty ? videoFormats.first : null;

  MediaFormatItem? get primaryAudio =>
      audioFormats.isNotEmpty ? audioFormats.first : null;

  /// Parses genuine API responses from `https://www.noobs-api.pro.bd/m/alldl`
  /// without ever fabricating formats or download URLs.
  static MediaInfo? fromApiJson(
    Map<String, dynamic> raw, {
    required String fallbackInputUrl,
  }) {
    // Some endpoints wrap payloads under `data` or `result`.
    final Map<String, dynamic> data;
    if (raw['data'] is Map<String, dynamic>) {
      data = raw['data'] as Map<String, dynamic>;
    } else if (raw['result'] is Map<String, dynamic>) {
      data = raw['result'] as Map<String, dynamic>;
    } else {
      data = raw;
    }

    final inputUrl =
        (data['inputUrl'] ?? raw['inputUrl'] ?? fallbackInputUrl).toString();
    final platform =
        (data['platform'] ?? raw['platform'] ?? 'media').toString().toLowerCase();
    final rawTitle =
        (data['title'] ?? raw['title'] ?? data['desc'] ?? 'Untitled Media')
            .toString()
            .trim();
    final title = rawTitle.isEmpty ? 'Untitled Media' : rawTitle;
    final thumbnail = _firstNonEmptyString([
      data['thumbnail'],
      raw['thumbnail'],
      data['cover'],
      data['thumb'],
      data['image'],
    ]);
    final author = _firstNonEmptyString([
      data['author'],
      data['channel'],
      data['uploader'],
      data['creator'],
    ]);
    final duration = _parseDuration(data['duration'] ?? raw['duration']);

    final formats = <MediaFormatItem>[];
    final seenUrls = <String>{};

    void addFormat({
      required String? url,
      required String quality,
      required String format,
      required MediaKind kind,
      String? label,
      int? fileSizeBytes,
      String? mimeType,
    }) {
      final cleanUrl = url?.trim() ?? '';
      if (cleanUrl.isEmpty ||
          (!cleanUrl.startsWith('http://') &&
              !cleanUrl.startsWith('https://'))) {
        return;
      }
      if (!seenUrls.add(cleanUrl)) return;
      final cleanFmt = format.replaceAll('.', '').toLowerCase();
      formats.add(
        MediaFormatItem(
          id: '${kind.name}_${formats.length}',
          label: label ??
              (kind == MediaKind.audio
                  ? 'Audio Only (${cleanFmt.toUpperCase()})'
                  : '$quality • ${cleanFmt.toUpperCase()}'),
          quality: quality,
          format: cleanFmt.isEmpty
              ? (kind == MediaKind.audio ? 'mp3' : 'mp4')
              : cleanFmt,
          kind: kind,
          downloadUrl: cleanUrl,
          fileSizeBytes: fileSizeBytes,
          mimeType: mimeType,
        ),
      );
    }

    // 1. Check multi-format arrays if returned by any platform/provider
    final listCandidates = [
      data['formats'],
      data['medias'],
      data['links'],
      data['downloads'],
      data['qualities'],
      raw['formats'],
      raw['medias'],
    ];

    for (final candidate in listCandidates) {
      if (candidate is List) {
        for (final entry in candidate) {
          if (entry is Map) {
            final map = Map<String, dynamic>.from(entry);
            final entryUrl = _firstNonEmptyString([
              map['url'],
              map['downloadUrl'],
              map['link'],
              map['src'],
            ]);
            final typeStr =
                (map['type'] ?? map['mimeType'] ?? map['format'] ?? '')
                    .toString()
                    .toLowerCase();
            final extStr = (map['ext'] ??
                    map['extension'] ??
                    map['format'] ??
                    (typeStr.contains('audio') ? 'mp3' : 'mp4'))
                .toString()
                .toLowerCase();
            final isAudio = typeStr.contains('audio') ||
                extStr == 'mp3' ||
                extStr == 'm4a' ||
                extStr == 'ogg' ||
                extStr == 'opus';
            final qualityStr = _firstNonEmptyString([
                  map['quality'],
                  map['resolution'],
                  map['label'],
                ]) ??
                (isAudio ? 'Audio' : 'Source');
            final sizeVal = map['size'] ?? map['fileSize'] ?? map['bytes'];
            addFormat(
              url: entryUrl,
              quality: qualityStr,
              format: extStr.length <= 5 ? extStr : (isAudio ? 'mp3' : 'mp4'),
              kind: isAudio ? MediaKind.audio : MediaKind.video,
              fileSizeBytes:
                  sizeVal is int ? sizeVal : int.tryParse('${sizeVal ?? ''}'),
              mimeType: map['mimeType']?.toString(),
            );
          }
        }
      }
    }

    // 2. Named HD / SD / primary video fields
    final hdUrl = _firstNonEmptyString([data['hd'], data['hdUrl'], data['video_hd']]);
    if (hdUrl != null) {
      addFormat(
        url: hdUrl,
        quality: 'HD',
        format: (data['format'] ?? 'mp4').toString(),
        kind: MediaKind.video,
      );
    }

    final sdUrl = _firstNonEmptyString([data['sd'], data['sdUrl'], data['video_sd']]);
    if (sdUrl != null) {
      addFormat(
        url: sdUrl,
        quality: 'SD',
        format: (data['format'] ?? 'mp4').toString(),
        kind: MediaKind.video,
      );
    }

    // 3. Primary `url` / `video` field (YouTube, TikTok, Instagram, Facebook, etc.)
    final primaryUrl = _firstNonEmptyString([
      data['url'],
      raw['url'],
      data['video'],
      data['videoUrl'],
      data['downloadUrl'],
    ]);
    if (primaryUrl != null) {
      final declaredFormat =
          (data['format'] ?? raw['format'] ?? 'mp4').toString().toLowerCase();
      final detectedQuality = _firstNonEmptyString([
            data['quality'],
            raw['quality'],
            data['resolution'],
            GhostFormatters.extractQualityFromTitle(title),
          ]) ??
          'Original';
      final isAudioOnly = declaredFormat == 'mp3' ||
          declaredFormat == 'm4a' ||
          declaredFormat == 'wav' ||
          declaredFormat == 'aac';
      addFormat(
        url: primaryUrl,
        quality: detectedQuality,
        format: declaredFormat.isEmpty ? 'mp4' : declaredFormat,
        kind: isAudioOnly ? MediaKind.audio : MediaKind.video,
        label: isAudioOnly
            ? 'Audio (${declaredFormat.toUpperCase()})'
            : '$detectedQuality Video (${declaredFormat.toUpperCase()})',
      );
    }

    // 4. Audio-only track (`music`, `audio`, `mp3`) — e.g. TikTok returns `music`
    final audioUrl = _firstNonEmptyString([
      data['music'],
      raw['music'],
      data['audio'],
      raw['audio'],
      data['audioUrl'],
      data['mp3'],
    ]);
    if (audioUrl != null) {
      final audioExt = audioUrl.contains('audio_mpeg') || audioUrl.endsWith('.mp3')
          ? 'mp3'
          : (audioUrl.endsWith('.m4a') ? 'm4a' : 'mp3');
      addFormat(
        url: audioUrl,
        quality: 'Original Audio',
        format: audioExt,
        kind: MediaKind.audio,
        label: 'Audio Only (${audioExt.toUpperCase()})',
        mimeType: audioExt == 'mp3' ? 'audio/mpeg' : 'audio/mp4',
      );
    }

    if (formats.isEmpty) {
      return null;
    }

    return MediaInfo(
      inputUrl: inputUrl,
      platform: platform,
      title: title,
      thumbnailUrl: thumbnail,
      author: author,
      duration: duration,
      formats: formats,
      resolvedAt: DateTime.now(),
    );
  }

  static String? _firstNonEmptyString(List<dynamic> values) {
    for (final v in values) {
      if (v is String && v.trim().isNotEmpty) return v.trim();
    }
    return null;
  }

  static Duration? _parseDuration(dynamic value) {
    if (value == null) return null;
    if (value is int && value > 0) return Duration(seconds: value);
    if (value is double && value > 0) return Duration(seconds: value.round());
    final str = value.toString().trim();
    final asInt = int.tryParse(str);
    if (asInt != null && asInt > 0) return Duration(seconds: asInt);
    final parts = str.split(':').map(int.tryParse).toList();
    if (parts.every((p) => p != null)) {
      if (parts.length == 2) {
        return Duration(minutes: parts[0]!, seconds: parts[1]!);
      }
      if (parts.length == 3) {
        return Duration(hours: parts[0]!, minutes: parts[1]!, seconds: parts[2]!);
      }
    }
    return null;
  }
}
