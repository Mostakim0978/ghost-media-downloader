import 'package:material_ui/material_ui.dart';
import '../../core/theme/ghost_colors.dart';
import '../../data/services/app_controller.dart';
import '../widgets/cyber_background.dart';
import '../widgets/ghost_nav_bar.dart';
import '../widgets/glass_card.dart';
import 'browser_screen.dart';
import 'downloads_screen.dart';
import 'favorites_screen.dart';
import 'history_screen.dart';
import 'home_screen.dart';
import 'settings_screen.dart';

class MainShell extends StatefulWidget {
  final VoidCallback onReplayOnboarding;

  const MainShell({super.key, required this.onReplayOnboarding});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  String? _browserTargetUrl;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        GhostScope.of(context).checkClipboardForSupportedUrl();
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      GhostScope.of(context).checkClipboardForSupportedUrl();
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = GhostScope.of(context);
    final width = MediaQuery.of(context).size.width;
    final useRail = width >= 720;
    final extendedRail = width >= 1100;

    final screens = <Widget>[
      HomeScreen(
        onOpenInBrowser: (url) => setState(() => _browserTargetUrl = url),
      ),
      const DownloadsScreen(),
      BrowserScreen(externalInitialUrl: _browserTargetUrl),
      const HistoryScreen(),
      const FavoritesScreen(),
      SettingsScreen(onReplayOnboarding: widget.onReplayOnboarding),
    ];

    final content = Stack(
      children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 240),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: KeyedSubtree(
            key: ValueKey<int>(app.selectedTab),
            child: screens[app.selectedTab],
          ),
        ),
        // Opt-in Automatic Clipboard Detection Banner
        if (app.detectedClipboardUrl != null)
          Positioned(
            left: 16,
            right: 16,
            top: 12,
            child: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: GlassCard(
                    highlightGlow: true,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    borderColor: GhostColors.neonCyan,
                    child: Row(
                      children: [
                        const Icon(Icons.content_paste_go_rounded,
                            color: GhostColors.neonCyan, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text(
                                'Supported URL detected in clipboard',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: GhostColors.textPrimary,
                                ),
                              ),
                              Text(
                                app.detectedClipboardUrl!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: GhostColors.neonCyan,
                                ),
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            final url = app.detectedClipboardUrl!;
                            app.dismissClipboardBanner();
                            app.sendUrlToDownloader(url);
                          },
                          child: const Text(
                            'Extract',
                            style: TextStyle(
                              color: GhostColors.neonCyan,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: app.dismissClipboardBanner,
                          icon: const Icon(Icons.close_rounded,
                              size: 18, color: GhostColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        if (!useRail)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: GhostBottomNavBar(
              currentIndex: app.selectedTab,
              activeDownloadsCount: app.downloads.activeCount,
              onTap: app.setTab,
            ),
          ),
      ],
    );

    return Scaffold(
      body: CyberBackground(
        enableParticles: app.settings.enableParticles,
        glowIntensity: app.settings.glowIntensity,
        child: useRail
            ? Row(
                children: [
                  GhostSideRail(
                    currentIndex: app.selectedTab,
                    activeDownloadsCount: app.downloads.activeCount,
                    onTap: app.setTab,
                    extended: extendedRail,
                  ),
                  Expanded(child: content),
                ],
              )
            : content,
      ),
    );
  }
}
