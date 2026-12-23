import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/ghost_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/providers/media_provider.dart';
import '../../data/services/app_controller.dart';
import '../../data/services/platform_saver.dart';
import '../widgets/glass_card.dart';
import '../widgets/neon_button.dart';

class SettingsScreen extends StatefulWidget {
  final VoidCallback onReplayOnboarding;

  const SettingsScreen({super.key, required this.onReplayOnboarding});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  StorageUsageInfo? _storageInfo;
  bool _loadingStorage = true;
  bool _testingApi = false;
  ProviderHealthResult? _healthResult;
  late TextEditingController _proxyCtrl;
  bool _proxyInitialized = false;

  static const List<int> _accentPresets = [
    0xFFA855F7, // Neon Purple
    0xFF22D3EE, // Cyber Cyan
    0xFFEC4899, // Neon Magenta
    0xFF6366F1, // Electric Indigo
  ];

  @override
  void initState() {
    super.initState();
    _proxyCtrl = TextEditingController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final app = GhostScope.of(context);
    if (!_proxyInitialized) {
      _proxyCtrl.text = app.settings.proxyBaseUrl;
      _proxyInitialized = true;
      _refreshStorage(app);
    }
  }

  @override
  void dispose() {
    _proxyCtrl.dispose();
    super.dispose();
  }

  Future<void> _refreshStorage(AppController app) async {
    setState(() => _loadingStorage = true);
    try {
      final info = await app.downloads.getStorageUsage();
      if (mounted) {
        setState(() {
          _storageInfo = info;
          _loadingStorage = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingStorage = false);
    }
  }

  Future<void> _testConnection(AppController app) async {
    setState(() {
      _testingApi = true;
      _healthResult = null;
    });
    final res = await app.provider.checkHealth();
    if (mounted) {
      setState(() {
        _testingApi = false;
        _healthResult = res;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = GhostScope.of(context);
    final s = app.settings;

    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 920),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 108),
            children: [
              Text(
                'SYSTEM CONTROL',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.8,
                  color: GhostColors.neonCyan.withValues(alpha: 0.9),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Settings',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 18),

              // Appearance & Theme
              _sectionTitle('APPEARANCE & ANIME CYBERPUNK THEME'),
              GlassCard(
                blurBackground: false,
                child: Column(
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Dark Cyberpunk Theme',
                          style: TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: const Text(
                        'Signature obsidian & dark-purple interface (enabled)',
                        style: TextStyle(fontSize: 12),
                      ),
                      value: s.darkThemeEnabled,
                      activeThumbColor: GhostColors.neonCyan,
                      onChanged: (v) =>
                          app.updateSettings(s.copyWith(darkThemeEnabled: v)),
                    ),
                    const Divider(),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Animated Background Particles',
                          style: TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: const Text(
                        'Floating neon particles & ambient cyber grid',
                        style: TextStyle(fontSize: 12),
                      ),
                      value: s.enableParticles,
                      activeThumbColor: GhostColors.neonCyan,
                      onChanged: (v) =>
                          app.updateSettings(s.copyWith(enableParticles: v)),
                    ),
                    const Divider(),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Neon Glow Intensity',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        Text(
                          '${(s.glowIntensity * 100).round()}%',
                          style: const TextStyle(
                            color: GhostColors.neonCyan,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      min: 0.3,
                      max: 1.4,
                      value: s.glowIntensity,
                      activeColor: GhostColors.neonCyan,
                      onChanged: (v) =>
                          app.updateSettings(s.copyWith(glowIntensity: v)),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Text(
                          'Neon Accent',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const Spacer(),
                        ..._accentPresets.map((hex) {
                          final selected = s.accentColorValue == hex;
                          return GestureDetector(
                            onTap: () => app.updateSettings(
                                s.copyWith(accentColorValue: hex)),
                            child: Container(
                              margin: const EdgeInsets.only(left: 10),
                              width: 26,
                              height: 26,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Color(hex),
                                border: Border.all(
                                  color: selected ? Colors.white : Colors.transparent,
                                  width: 2.2,
                                ),
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Downloader Preferences
              _sectionTitle('DOWNLOADER & CLIPBOARD'),
              GlassCard(
                blurBackground: false,
                child: Column(
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Default Quality Preference',
                          style: TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: const Text(
                        'Applied only when matching quality is returned by API',
                        style: TextStyle(fontSize: 12),
                      ),
                      trailing: DropdownButton<String>(
                        value: s.defaultQuality,
                        dropdownColor: GhostColors.elevatedCard,
                        underline: const SizedBox.shrink(),
                        items: const [
                          DropdownMenuItem(value: 'highest', child: Text('Highest')),
                          DropdownMenuItem(value: '720p', child: Text('720p')),
                          DropdownMenuItem(value: '480p', child: Text('480p')),
                          DropdownMenuItem(value: '360p', child: Text('360p')),
                          DropdownMenuItem(value: 'audio', child: Text('Audio Only')),
                        ],
                        onChanged: (v) {
                          if (v != null) {
                            app.updateSettings(s.copyWith(defaultQuality: v));
                          }
                        },
                      ),
                    ),
                    const Divider(),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Concurrent Downloads',
                          style: TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: const Text(
                        'Maximum simultaneous active transfers in queue',
                        style: TextStyle(fontSize: 12),
                      ),
                      trailing: DropdownButton<int>(
                        value: s.maxConcurrentDownloads,
                        dropdownColor: GhostColors.elevatedCard,
                        underline: const SizedBox.shrink(),
                        items: const [1, 2, 3, 4]
                            .map((n) => DropdownMenuItem(value: n, child: Text('$n')))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            app.updateSettings(
                                s.copyWith(maxConcurrentDownloads: v));
                          }
                        },
                      ),
                    ),
                    const Divider(),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Auto Clipboard Detection',
                          style: TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: const Text(
                        'Opt-in: detects supported media URLs when returning to GHOST',
                        style: TextStyle(fontSize: 12),
                      ),
                      value: s.autoClipboardDetection,
                      activeThumbColor: GhostColors.neonCyan,
                      onChanged: (v) async {
                        await app.updateSettings(
                            s.copyWith(autoClipboardDetection: v));
                        if (v) {
                          await app.checkClipboardForSupportedUrl();
                        }
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Storage & Download Location
              _sectionTitle('STORAGE & DOWNLOAD LOCATION'),
              GlassCard(
                blurBackground: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.folder_outlined,
                            color: GhostColors.neonCyan, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Download Location',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _loadingStorage
                                    ? 'Checking storage...'
                                    : (_storageInfo?.locationLabel ??
                                        'Default App Storage'),
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: GhostColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Refresh Storage Info',
                          onPressed: () => _refreshStorage(app),
                          icon: const Icon(Icons.refresh_rounded,
                              size: 19, color: GhostColors.neonCyan),
                        ),
                      ],
                    ),
                    const Divider(height: 22),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _storageMetric(
                          'Local Files',
                          '${_storageInfo?.fileCount ?? 0}',
                        ),
                        _storageMetric(
                          'Local Disk Used',
                          GhostFormatters.formatBytes(
                              _storageInfo?.usedBytes ?? 0),
                        ),
                        _storageMetric(
                          'Total Downloaded',
                          GhostFormatters.formatBytes(
                              app.downloads.totalBytesDownloaded),
                        ),
                      ],
                    ),
                    const Divider(height: 22),
                    Row(
                      children: [
                        Expanded(
                          child: NeonButton(
                            label: 'Clear Download History',
                            icon: Icons.delete_sweep_outlined,
                            secondary: true,
                            compact: true,
                            accentColor: GhostColors.error,
                            onPressed: () => _confirmClearHistory(context, app),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // API Provider & Backend Proxy
              _sectionTitle('API PROVIDER & BACKEND PROXY'),
              GlassCard(
                blurBackground: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Active Route: ${app.provider.activeEndpointDisplay}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: GhostColors.neonCyan,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _proxyCtrl,
                      decoration: const InputDecoration(
                        labelText: 'GHOST Backend Proxy URL (optional on Mobile)',
                        hintText: 'Leave empty for same-origin on Web, or https://your-proxy.example.com',
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (!kIsWeb)
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Route Mobile Requests via Proxy',
                            style: TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: const Text(
                          'Keep off to connect directly to noobs-api.pro.bd on Android/iOS',
                          style: TextStyle(fontSize: 12),
                        ),
                        value: s.useProxyOnMobile,
                        activeThumbColor: GhostColors.neonCyan,
                        onChanged: (v) =>
                            app.updateSettings(s.copyWith(useProxyOnMobile: v)),
                      ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: NeonButton(
                            label: 'Save Proxy URL',
                            icon: Icons.save_outlined,
                            secondary: true,
                            compact: true,
                            onPressed: () async {
                              await app.updateSettings(
                                s.copyWith(proxyBaseUrl: _proxyCtrl.text.trim()),
                              );
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                      content: Text('API routing configuration saved.')),
                                );
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: NeonButton(
                            label: 'Test Connection',
                            icon: Icons.wifi_tethering_rounded,
                            loading: _testingApi,
                            compact: true,
                            onPressed: () => _testConnection(app),
                          ),
                        ),
                      ],
                    ),
                    if (_healthResult != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: (_healthResult!.healthy
                                  ? GhostColors.success
                                  : GhostColors.error)
                              .withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: (_healthResult!.healthy
                                    ? GhostColors.success
                                    : GhostColors.error)
                                .withValues(alpha: 0.45),
                          ),
                        ),
                        child: Text(
                          _healthResult!.message,
                          style: const TextStyle(fontSize: 12.5),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // About & Legal
              _sectionTitle('ABOUT GHOST & LEGAL'),
              GlassCard(
                blurBackground: false,
                child: Column(
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.asset(
                          AppConstants.appIconAsset,
                          width: 44,
                          height: 44,
                          fit: BoxFit.cover,
                        ),
                      ),
                      title: const Text(
                        '${AppConstants.appName} — ${AppConstants.tagline}',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: const Text(
                        'Version ${AppConstants.version} • Developer: ${AppConstants.developer}\n${AppConstants.copyright}',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                    const Divider(),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.auto_awesome_outlined,
                          color: GhostColors.neonCyan),
                      title: const Text('Replay Onboarding Tour'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: widget.onReplayOnboarding,
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.privacy_tip_outlined,
                          color: GhostColors.neonPurple),
                      title: const Text('Privacy Policy'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => _showLegalDialog(
                        context,
                        'Privacy Policy',
                        AppConstants.privacyPolicyText,
                      ),
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.gavel_rounded,
                          color: GhostColors.cyberMagenta),
                      title: const Text('Terms of Service'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => _showLegalDialog(
                        context,
                        'Terms of Service',
                        AppConstants.termsOfServiceText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 2),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.4,
          color: GhostColors.neonCyan,
        ),
      ),
    );
  }

  Widget _storageMetric(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: GhostColors.textPrimary,
          ),
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: GhostColors.textMuted),
        ),
      ],
    );
  }

  Future<void> _confirmClearHistory(
      BuildContext context, AppController app) async {
    var deleteFiles = false;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setModalState) => AlertDialog(
          title: const Text('Clear Download History?'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Remove all non-active download records from History and Downloads.',
              ),
              if (!kIsWeb) ...[
                const SizedBox(height: 12),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: deleteFiles,
                  onChanged: (v) => setModalState(() => deleteFiles = v == true),
                  title: const Text(
                    'Also delete local media files',
                    style: TextStyle(fontSize: 13),
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: GhostColors.error),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Clear'),
            ),
          ],
        ),
      ),
    );
    if (ok == true) {
      await app.downloads.clearHistory(deleteFiles: deleteFiles);
      await _refreshStorage(app);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Download history cleared.')),
        );
      }
    }
  }

  void _showLegalDialog(BuildContext context, String title, String body) {
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(title),
        content: SizedBox(
          width: 480,
          child: SingleChildScrollView(
            child: Text(
              body,
              style: const TextStyle(
                fontSize: 13,
                height: 1.5,
                color: GhostColors.textSecondary,
              ),
            ),
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
