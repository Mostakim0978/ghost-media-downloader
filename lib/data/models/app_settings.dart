import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/ghost_colors.dart';

class AppSettings {
  final bool darkThemeEnabled;
  final bool enableParticles;
  final double glowIntensity;
  final int accentColorValue;
  final String defaultQuality; // highest, 720p, 480p, 360p, audio
  final bool autoClipboardDetection;
  final int maxConcurrentDownloads;
  final String proxyBaseUrl;
  final bool useProxyOnMobile;
  final bool onboardingCompleted;
  final String? preferredDownloadSubfolder;

  const AppSettings({
    this.darkThemeEnabled = true,
    this.enableParticles = true,
    this.glowIntensity = 1.0,
    this.accentColorValue = 0xFFA855F7,
    this.defaultQuality = 'highest',
    this.autoClipboardDetection = false,
    this.maxConcurrentDownloads = 2,
    this.proxyBaseUrl = AppConstants.compileTimeProxyUrl,
    this.useProxyOnMobile = false,
    this.onboardingCompleted = false,
    this.preferredDownloadSubfolder = 'GHOST',
  });

  Color get accentColor => Color(accentColorValue);

  AppSettings copyWith({
    bool? darkThemeEnabled,
    bool? enableParticles,
    double? glowIntensity,
    int? accentColorValue,
    String? defaultQuality,
    bool? autoClipboardDetection,
    int? maxConcurrentDownloads,
    String? proxyBaseUrl,
    bool? useProxyOnMobile,
    bool? onboardingCompleted,
    String? preferredDownloadSubfolder,
  }) {
    return AppSettings(
      darkThemeEnabled: darkThemeEnabled ?? this.darkThemeEnabled,
      enableParticles: enableParticles ?? this.enableParticles,
      glowIntensity: glowIntensity ?? this.glowIntensity,
      accentColorValue: accentColorValue ?? this.accentColorValue,
      defaultQuality: defaultQuality ?? this.defaultQuality,
      autoClipboardDetection:
          autoClipboardDetection ?? this.autoClipboardDetection,
      maxConcurrentDownloads:
          maxConcurrentDownloads ?? this.maxConcurrentDownloads,
      proxyBaseUrl: proxyBaseUrl ?? this.proxyBaseUrl,
      useProxyOnMobile: useProxyOnMobile ?? this.useProxyOnMobile,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      preferredDownloadSubfolder:
          preferredDownloadSubfolder ?? this.preferredDownloadSubfolder,
    );
  }

  Map<String, dynamic> toJson() => {
        'darkThemeEnabled': darkThemeEnabled,
        'enableParticles': enableParticles,
        'glowIntensity': glowIntensity,
        'accentColorValue': accentColorValue,
        'defaultQuality': defaultQuality,
        'autoClipboardDetection': autoClipboardDetection,
        'maxConcurrentDownloads': maxConcurrentDownloads,
        'proxyBaseUrl': proxyBaseUrl,
        'useProxyOnMobile': useProxyOnMobile,
        'onboardingCompleted': onboardingCompleted,
        'preferredDownloadSubfolder': preferredDownloadSubfolder,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    return AppSettings(
      darkThemeEnabled: json['darkThemeEnabled'] != false,
      enableParticles: json['enableParticles'] != false,
      glowIntensity: ((json['glowIntensity'] as num?)?.toDouble() ?? 1.0)
          .clamp(0.2, 1.5),
      accentColorValue:
          (json['accentColorValue'] as num?)?.toInt() ??
              GhostColors.neonPurple.toARGB32(),
      defaultQuality: json['defaultQuality']?.toString() ?? 'highest',
      autoClipboardDetection: json['autoClipboardDetection'] == true,
      maxConcurrentDownloads:
          ((json['maxConcurrentDownloads'] as num?)?.toInt() ?? 2).clamp(1, 4),
      proxyBaseUrl:
          json['proxyBaseUrl']?.toString() ?? AppConstants.compileTimeProxyUrl,
      useProxyOnMobile: json['useProxyOnMobile'] == true,
      onboardingCompleted: json['onboardingCompleted'] == true,
      preferredDownloadSubfolder:
          json['preferredDownloadSubfolder']?.toString() ?? 'GHOST',
    );
  }
}
