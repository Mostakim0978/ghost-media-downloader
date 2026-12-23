class FavoriteItem {
  final String id;
  final String sourceUrl;
  final String title;
  final String platform;
  final String? thumbnailUrl;
  final String? lastMediaUrl;
  final String? localFilePath;
  final String format;
  final DateTime savedAt;

  const FavoriteItem({
    required this.id,
    required this.sourceUrl,
    required this.title,
    required this.platform,
    this.thumbnailUrl,
    this.lastMediaUrl,
    this.localFilePath,
    this.format = 'mp4',
    required this.savedAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'sourceUrl': sourceUrl,
        'title': title,
        'platform': platform,
        'thumbnailUrl': thumbnailUrl,
        'lastMediaUrl': lastMediaUrl,
        'localFilePath': localFilePath,
        'format': format,
        'savedAt': savedAt.toIso8601String(),
      };

  factory FavoriteItem.fromJson(Map<String, dynamic> json) {
    return FavoriteItem(
      id: json['id']?.toString() ?? '',
      sourceUrl: json['sourceUrl']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Saved Media',
      platform: json['platform']?.toString() ?? 'media',
      thumbnailUrl: json['thumbnailUrl']?.toString(),
      lastMediaUrl: json['lastMediaUrl']?.toString(),
      localFilePath: json['localFilePath']?.toString(),
      format: json['format']?.toString() ?? 'mp4',
      savedAt: DateTime.tryParse(json['savedAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}
