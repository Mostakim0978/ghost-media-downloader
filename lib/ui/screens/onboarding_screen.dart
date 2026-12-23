import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/ghost_colors.dart';
import '../widgets/cyber_background.dart';
import '../widgets/glass_card.dart';
import '../widgets/neon_button.dart';

class OnboardingScreen extends StatefulWidget {
  final VoidCallback onComplete;

  const OnboardingScreen({super.key, required this.onComplete});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _page = 0;

  static const _slides = [
    (
      badge: 'MULTI-PLATFORM ENGINE',
      title: 'Download Beyond Limits',
      subtitle:
          'Extract direct video and audio streams from TikTok, YouTube, Instagram, Facebook, CapCut, and TeraBox through a clean modular API layer.',
      image: AppConstants.onboardingHeroAsset,
      icon: Icons.bolt_rounded,
    ),
    (
      badge: 'SMART QUEUE & OFFLINE VAULT',
      title: 'Real Progress & Full Control',
      subtitle:
          'Queue multiple downloads simultaneously, monitor live speed and bytes transferred, pause & resume where supported, and manage saved media cleanly.',
      image: AppConstants.mascotAsset,
      icon: Icons.download_for_offline_rounded,
    ),
    (
      badge: 'BUILT-IN CYBER PLAYER',
      title: 'Watch, Listen & Stay Private',
      subtitle:
          'Enjoy an integrated cyberpunk player with speed controls and fullscreen mode. GHOST never stores your social passwords or tracks your activity.',
      image: AppConstants.appIconAsset,
      icon: Icons.shield_outlined,
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isLast = _page == _slides.length - 1;
    return Scaffold(
      body: CyberBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${AppConstants.appName} • v${AppConstants.version}',
                          style: GoogleFonts.orbitron(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: GhostColors.neonCyan,
                            letterSpacing: 1.5,
                          ),
                        ),
                        TextButton(
                          onPressed: widget.onComplete,
                          child: const Text(
                            'Skip',
                            style: TextStyle(color: GhostColors.textSecondary),
                          ),
                        ),
                      ],
                    ),
                    Expanded(
                      child: PageView.builder(
                        controller: _pageController,
                        itemCount: _slides.length,
                        onPageChanged: (i) => setState(() => _page = i),
                        itemBuilder: (context, i) {
                          final s = _slides[i];
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Expanded(
                                  child: GlassCard(
                                    padding: const EdgeInsets.all(6),
                                    highlightGlow: true,
                                    borderRadius: 26,
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(20),
                                      child: Image.asset(
                                        s.image,
                                        width: double.infinity,
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 24),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: GhostColors.neonPurple
                                        .withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: GhostColors.neonCyan
                                          .withValues(alpha: 0.45),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(s.icon,
                                          size: 14, color: GhostColors.neonCyan),
                                      const SizedBox(width: 6),
                                      Text(
                                        s.badge,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 1.2,
                                          color: GhostColors.neonCyan,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Text(
                                  s.title,
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.orbitron(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    color: GhostColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  s.subtitle,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    color: GhostColors.textSecondary,
                                    height: 1.5,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(_slides.length, (i) {
                        final active = i == _page;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: active ? 28 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            gradient: active ? GhostColors.rgbAccentGradient : null,
                            color: active
                                ? null
                                : GhostColors.neonPurple.withValues(alpha: 0.3),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: NeonButton(
                        label: isLast ? 'Launch GHOST' : 'Next',
                        icon: isLast
                            ? Icons.rocket_launch_rounded
                            : Icons.arrow_forward_rounded,
                        onPressed: () {
                          if (isLast) {
                            widget.onComplete();
                          } else {
                            _pageController.nextPage(
                              duration: const Duration(milliseconds: 320),
                              curve: Curves.easeOutCubic,
                            );
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
