import 'package:material_ui/material_ui.dart';

class SupportedPlatform {
  final String id;
  final String name;
  final String shortLabel;
  final List<String> hostHints;
  final String samplePortalUrl;
  final Color accentColor;
  final IconData icon;

  const SupportedPlatform({
    required this.id,
    required this.name,
    required this.shortLabel,
    required this.hostHints,
    required this.samplePortalUrl,
    required this.accentColor,
    required this.icon,
  });
}

class AppConstants {
  static const String appName = 'GHOST';
  static const String tagline = 'Download Beyond Limits';
  static const String developer = 'Mostakim';
  static const String version = '1.0.0';
  static const String copyright = '© 2026 Mostakim • GHOST Media Suite';

  /// Primary direct API endpoint (used on native mobile by default).
  static const String defaultDirectApiBase =
      'https://www.noobs-api.pro.bd/m/alldl';

  /// Compile-time optional backend proxy override (`--dart-define=GHOST_PROXY_URL=https://...`).
  static const String compileTimeProxyUrl = String.fromEnvironment(
    'GHOST_PROXY_URL',
    defaultValue: '',
  );

  static const Duration apiTimeout = Duration(seconds: 28);

  static const String mascotAsset = 'assets/images/ghost_mascot.jpg';
  static const String appIconAsset = 'assets/images/ghost_app_icon.jpg';
  static const String onboardingHeroAsset =
      'assets/images/ghost_onboarding_cyberhub.jpg';

  /// Exact 6 platforms reported as supported by https://www.noobs-api.pro.bd/m/alldl
  static const List<SupportedPlatform> supportedPlatforms = [
    SupportedPlatform(
      id: 'youtube',
      name: 'YouTube',
      shortLabel: 'YT',
      hostHints: ['youtube.com', 'youtu.be', 'music.youtube.com'],
      samplePortalUrl: 'https://www.youtube.com',
      accentColor: Color(0xFFFF3B5C),
      icon: Icons.play_circle_filled_rounded,
    ),
    SupportedPlatform(
      id: 'tiktok',
      name: 'TikTok',
      shortLabel: 'TT',
      hostHints: ['tiktok.com', 'vm.tiktok.com', 'vt.tiktok.com'],
      samplePortalUrl: 'https://www.tiktok.com',
      accentColor: Color(0xFF22D3EE),
      icon: Icons.music_video_rounded,
    ),
    SupportedPlatform(
      id: 'instagram',
      name: 'Instagram',
      shortLabel: 'IG',
      hostHints: ['instagram.com', 'instagr.am'],
      samplePortalUrl: 'https://www.instagram.com',
      accentColor: Color(0xFFEC4899),
      icon: Icons.camera_alt_rounded,
    ),
    SupportedPlatform(
      id: 'facebook',
      name: 'Facebook',
      shortLabel: 'FB',
      hostHints: ['facebook.com', 'fb.watch', 'm.facebook.com'],
      samplePortalUrl: 'https://www.facebook.com',
      accentColor: Color(0xFF3B82F6),
      icon: Icons.ondemand_video_rounded,
    ),
    SupportedPlatform(
      id: 'capcut',
      name: 'CapCut',
      shortLabel: 'CC',
      hostHints: ['capcut.com'],
      samplePortalUrl: 'https://www.capcut.com',
      accentColor: Color(0xFFA855F7),
      icon: Icons.auto_fix_high_rounded,
    ),
    SupportedPlatform(
      id: 'terabox',
      name: 'TeraBox',
      shortLabel: 'TB',
      hostHints: ['terabox.com', 'teraboxapp.com', '1024tera.com'],
      samplePortalUrl: 'https://www.terabox.com',
      accentColor: Color(0xFF38BDF8),
      icon: Icons.cloud_download_rounded,
    ),
  ];

  static SupportedPlatform? detectPlatform(String rawUrl) {
    final uri = Uri.tryParse(rawUrl.trim());
    if (uri == null || uri.host.isEmpty) return null;
    final host = uri.host.toLowerCase();
    for (final p in supportedPlatforms) {
      for (final hint in p.hostHints) {
        if (host == hint || host.endsWith('.$hint')) {
          return p;
        }
      }
    }
    return null;
  }

  static SupportedPlatform? findPlatformById(String? id) {
    if (id == null || id.isEmpty) return null;
    final lower = id.toLowerCase();
    for (final p in supportedPlatforms) {
      if (p.id == lower || p.name.toLowerCase() == lower) return p;
    }
    return null;
  }

  static const String privacyPolicyText = '''
GHOST — Privacy Policy
Effective Date: December 2026
Developer: Mostakim

1. Zero Account & Password Collection
GHOST never asks for, intercepts, or stores your passwords, session cookies, or private credentials from any social media platform.

2. Local-First Data Storage
Your download history, favorites, queue metadata, and app preferences are stored locally on your device using platform storage (SharedPreferences / app sandbox). You can wipe your history at any time in Settings.

3. Clipboard Privacy
Automatic clipboard URL detection is strictly opt-in. GHOST only checks clipboard text when you explicitly enable the feature in Settings or press the Paste button. Clipboard contents are never uploaded unless you tap Download/Analyze.

4. Network Requests
When you request media metadata, only the target URL you submit is transmitted to the configured resolution API (or your self-hosted GHOST Backend Proxy). No personal telemetry, device IMEI, contacts, or advertising trackers are collected.

5. File Access
On Android and iOS, GHOST saves media only to the designated GHOST downloads directory within allowed storage boundaries.
''';

  static const String termsOfServiceText = '''
GHOST — Terms of Service
Developer: Mostakim

1. Responsible Use
GHOST is a personal media management and download utility designed for publicly accessible media streams supported by the configured API provider.

2. Respect Platform Rights & Protections
You agree to use GHOST only for content you own, have permission to download, or that is legally permitted for personal offline use in your jurisdiction. GHOST does not bypass authentication walls, DRM encryption, private account restrictions, or paywalls.

3. Third-Party Services
Media extraction depends on the external API provider configured in the application. Availability, supported qualities, and link expiration depend on upstream responses and are provided "as is" without warranty.

4. Intellectual Property
The GHOST application code, brand identity ("GHOST — Download Beyond Limits"), and original cyberpunk anime mascot artwork are © 2026 Mostakim. All third-party platform names remain the property of their respective owners.
''';
}
