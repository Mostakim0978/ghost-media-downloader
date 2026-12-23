import 'package:flutter_test/flutter_test.dart';
import 'package:ghost_downloader/core/constants/app_constants.dart';
import 'package:ghost_downloader/core/utils/formatters.dart';
import 'package:ghost_downloader/data/models/media_info.dart';

void main() {
  group('MediaInfo.fromApiJson real API payload parsing', () {
    test('parses YouTube single MP4 response without fabricating extra qualities', () {
      final raw = {
        'status': true,
        'inputUrl': 'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
        'platform': 'youtube',
        'title':
            'Rick Astley - Never Gonna Give You Up (Official Video) (4K Remaster) - Rick Astley (360p, h264).mp4',
        'thumbnail': 'https://i.ytimg.com/vi/dQw4w9WgXcQ/hqdefault.jpg',
        'url': 'https://www.noobs-api.pro.bd/m/ytDL?stream=abc123',
        'format': 'mp4',
      };

      final parsed = MediaInfo.fromApiJson(
        raw,
        fallbackInputUrl: raw['inputUrl'] as String,
      );

      expect(parsed, isNotNull);
      expect(parsed!.platform, 'youtube');
      expect(parsed.formats.length, 1);
      expect(parsed.videoFormats.length, 1);
      expect(parsed.audioFormats, isEmpty);
      expect(parsed.primaryVideo!.format, 'mp4');
      expect(parsed.primaryVideo!.downloadUrl,
          'https://www.noobs-api.pro.bd/m/ytDL?stream=abc123');
    });

    test('parses TikTok video + music audio-only response accurately', () {
      final raw = {
        'status': true,
        'inputUrl': 'https://www.tiktok.com/@scout2015/video/6718335390845095173',
        'platform': 'tiktok',
        'title': 'Sample TikTok Clip',
        'thumbnail': 'https://p16-common-sign.tiktokcdn-us.com/cover.jpg',
        'url': 'https://www.noobs-api.pro.bd/m/alldl?stream=video123',
        'music':
            'https://v16m.tiktokcdn-us.com/audio.mp3?mime_type=audio_mpeg',
      };

      final parsed = MediaInfo.fromApiJson(
        raw,
        fallbackInputUrl: raw['inputUrl'] as String,
      );

      expect(parsed, isNotNull);
      expect(parsed!.platform, 'tiktok');
      expect(parsed.formats.length, 2);
      expect(parsed.videoFormats.length, 1);
      expect(parsed.audioFormats.length, 1);
      expect(parsed.primaryAudio!.format, 'mp3');
    });

    test('returns null when API payload contains no valid stream URLs', () {
      final raw = {
        'status': true,
        'platform': 'instagram',
        'title': 'Empty item',
      };

      final parsed = MediaInfo.fromApiJson(
        raw,
        fallbackInputUrl: 'https://www.instagram.com/p/123/',
      );
      expect(parsed, isNull);
    });
  });

  group('Platform detection and formatters', () {
    test('detects all 6 supported platforms', () {
      expect(AppConstants.detectPlatform('https://youtu.be/dQw4w9WgXcQ')?.id,
          'youtube');
      expect(AppConstants.detectPlatform('https://www.tiktok.com/@a/video/1')?.id,
          'tiktok');
      expect(AppConstants.detectPlatform('https://www.instagram.com/reel/abc')?.id,
          'instagram');
      expect(AppConstants.detectPlatform('https://fb.watch/xyz')?.id, 'facebook');
      expect(AppConstants.detectPlatform('https://www.capcut.com/t/123')?.id,
          'capcut');
      expect(AppConstants.detectPlatform('https://terabox.com/s/123')?.id,
          'terabox');
      expect(AppConstants.detectPlatform('https://example.com/video'), isNull);
    });

    test('formats bytes and sanitizes filenames safely', () {
      expect(GhostFormatters.formatBytes(0), '0 B');
      expect(GhostFormatters.formatBytes(1536), '1.5 KB');
      expect(
        GhostFormatters.sanitizeFilename('Hello/World: Test?.mp4', 'mp4'),
        'Hello_World_ Test_.mp4',
      );
    });
  });
}
