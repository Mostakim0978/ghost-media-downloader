import 'package:intl/intl.dart';

class GhostFormatters {
  static String formatBytes(int bytes) {
    if (bytes <= 0) return '0 B';
    const units = ['B', 'KB', 'MB', 'GB', 'TB'];
    var value = bytes.toDouble();
    var unitIndex = 0;
    while (value >= 1024 && unitIndex < units.length - 1) {
      value /= 1024;
      unitIndex++;
    }
    return '${value.toStringAsFixed(value >= 100 || unitIndex == 0 ? 0 : 1)} ${units[unitIndex]}';
  }

  static String formatSpeed(double bytesPerSecond) {
    if (bytesPerSecond <= 0) return '0 KB/s';
    return '${formatBytes(bytesPerSecond.round())}/s';
  }

  static String formatDuration(Duration d) {
    final totalSeconds = d.inSeconds;
    if (totalSeconds < 0) return '00:00';
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;
    final mm = minutes.toString().padLeft(2, '0');
    final ss = seconds.toString().padLeft(2, '0');
    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:$mm:$ss';
    }
    return '$mm:$ss';
  }

  static String formatTimestamp(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return DateFormat('MMM d, yyyy').format(dt);
  }

  static bool isValidHttpUrl(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return false;
    final uri = Uri.tryParse(trimmed);
    if (uri == null) return false;
    if (uri.scheme != 'http' && uri.scheme != 'https') return false;
    return uri.host.isNotEmpty && uri.host.contains('.');
  }

  static String? extractFirstUrl(String text) {
    final regex = RegExp(r'https?://[^\s<>"{}|\\^`\[\]]+');
    final match = regex.firstMatch(text);
    return match?.group(0);
  }

  static String sanitizeFilename(String title, String extension) {
    final ext = extension.replaceAll('.', '').toLowerCase();
    var cleaned = title
        .replaceAll(RegExp(r'\.(mp4|mp3|m4a|webm|mkv|mov)$', caseSensitive: false), '')
        .replaceAll(RegExp(r'[^\w\s\-().]+', unicode: true), '_')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (cleaned.isEmpty) {
      cleaned = 'ghost_${DateTime.now().millisecondsSinceEpoch}';
    }
    if (cleaned.length > 72) {
      cleaned = cleaned.substring(0, 72).trim();
    }
    return '$cleaned.${ext.isEmpty ? 'mp4' : ext}';
  }

  static String? extractQualityFromTitle(String title) {
    final match = RegExp(r'\b(4320p|2160p|4K|1440p|1080p|720p|480p|360p|240p|144p)\b',
            caseSensitive: false)
        .firstMatch(title);
    return match?.group(1);
  }
}
