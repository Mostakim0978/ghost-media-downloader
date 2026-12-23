import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/ghost_colors.dart';
import '../widgets/glass_card.dart';
import '../widgets/neon_button.dart';
import 'browser_pane.dart';

/// Safe Web Browser Portal for Flutter Web.
/// Respects site X-Frame-Options / Content-Security-Policy (never bypasses
/// framing, auth, or DRM protections) while maintaining full history navigation,
/// quick platform launch, URL copying, and one-click send-to-downloader.
class _WebBrowserPane extends StatefulWidget {
  final String initialUrl;
  final ValueChanged<BrowserPaneController> onControllerReady;
  final ValueChanged<String> onUrlChanged;
  final ValueChanged<bool> onLoadingChanged;
  final void Function(bool canBack, bool canForward) onNavStateChanged;
  final VoidCallback onOpenExternal;
  final ValueChanged<String> onSendToDownloader;

  const _WebBrowserPane({
    required this.initialUrl,
    required this.onControllerReady,
    required this.onUrlChanged,
    required this.onLoadingChanged,
    required this.onNavStateChanged,
    required this.onOpenExternal,
    required this.onSendToDownloader,
  });

  @override
  State<_WebBrowserPane> createState() => _WebBrowserPaneState();
}

class _WebBrowserPaneState extends State<_WebBrowserPane>
    implements BrowserPaneController {
  final List<String> _history = [];
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _history.add(widget.initialUrl);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.onControllerReady(this);
      _notify();
    });
  }

  String get _currentUrl => _history[_index];

  void _notify() {
    widget.onUrlChanged(_currentUrl);
    widget.onNavStateChanged(_index > 0, _index < _history.length - 1);
  }

  @override
  Future<void> loadUrl(String url) async {
    widget.onLoadingChanged(true);
    setState(() {
      if (_index < _history.length - 1) {
        _history.removeRange(_index + 1, _history.length);
      }
      _history.add(url);
      _index = _history.length - 1;
    });
    _notify();
    await Future<void>.delayed(const Duration(milliseconds: 180));
    widget.onLoadingChanged(false);
  }

  @override
  Future<void> goBack() async {
    if (_index <= 0) return;
    setState(() => _index--);
    _notify();
  }

  @override
  Future<void> goForward() async {
    if (_index >= _history.length - 1) return;
    setState(() => _index++);
    _notify();
  }

  @override
  Future<void> reload() async {
    widget.onLoadingChanged(true);
    await Future<void>.delayed(const Duration(milliseconds: 220));
    widget.onLoadingChanged(false);
  }

  @override
  Widget build(BuildContext context) {
    final platform = AppConstants.detectPlatform(_currentUrl);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 108),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GlassCard(
            highlightGlow: true,
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        color: (platform?.accentColor ?? GhostColors.neonCyan)
                            .withValues(alpha: 0.16),
                      ),
                      child: Icon(
                        platform?.icon ?? Icons.public_rounded,
                        color: platform?.accentColor ?? GhostColors.neonCyan,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            platform != null
                                ? '${platform.name} Portal Active'
                                : 'Web Browser Session',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: GhostColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            _currentUrl,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: GhostColors.neonCyan,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: GhostColors.deepObsidian.withValues(alpha: 0.72),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: GhostColors.neonPurple.withValues(alpha: 0.25),
                    ),
                  ),
                  child: const Text(
                    'Web Browser Security Notice: Major media platforms (YouTube, TikTok, Instagram, Facebook) block third-party iframe embedding via X-Frame-Options / CSP. GHOST respects all website security policies — use Open External Tab to browse natively on web, or install the Android/iOS app for the full embedded WebView. Paste any media link in the address bar above to extract directly.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: GhostColors.textSecondary,
                      height: 1.45,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    NeonButton(
                      label: 'Open External Tab',
                      icon: Icons.open_in_new_rounded,
                      compact: true,
                      onPressed: widget.onOpenExternal,
                    ),
                    NeonButton(
                      label: 'Send URL to Downloader',
                      icon: Icons.bolt_rounded,
                      secondary: true,
                      compact: true,
                      onPressed: () => widget.onSendToDownloader(_currentUrl),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'QUICK PLATFORM PORTALS',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.5,
              color: GhostColors.neonCyan,
            ),
          ),
          const SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: AppConstants.supportedPlatforms.length,
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 230,
              mainAxisExtent: 74,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
            ),
            itemBuilder: (context, i) {
              final p = AppConstants.supportedPlatforms[i];
              return GlassCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                borderRadius: 15,
                blurBackground: false,
                borderColor: p.accentColor.withValues(alpha: 0.35),
                onTap: () => loadUrl(p.samplePortalUrl),
                child: Row(
                  children: [
                    Icon(p.icon, color: p.accentColor, size: 24),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: GhostColors.textPrimary,
                            ),
                          ),
                          Text(
                            p.hostHints.first,
                            style: const TextStyle(
                              fontSize: 11,
                              color: GhostColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

Widget buildBrowserPane({
  required String initialUrl,
  required ValueChanged<BrowserPaneController> onControllerReady,
  required ValueChanged<String> onUrlChanged,
  required ValueChanged<bool> onLoadingChanged,
  required void Function(bool canBack, bool canForward) onNavStateChanged,
  required VoidCallback onOpenExternal,
  required ValueChanged<String> onSendToDownloader,
}) {
  return _WebBrowserPane(
    initialUrl: initialUrl,
    onControllerReady: onControllerReady,
    onUrlChanged: onUrlChanged,
    onLoadingChanged: onLoadingChanged,
    onNavStateChanged: onNavStateChanged,
    onOpenExternal: onOpenExternal,
    onSendToDownloader: onSendToDownloader,
  );
}
