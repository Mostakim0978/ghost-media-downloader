import 'dart:ui';
import 'package:material_ui/material_ui.dart';
import '../../core/theme/ghost_colors.dart';
import 'ghost_logo.dart';

class GhostNavItem {
  final String label;
  final IconData icon;
  final IconData activeIcon;

  const GhostNavItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });
}

const List<GhostNavItem> kGhostNavItems = [
  GhostNavItem(
    label: 'Home',
    icon: Icons.home_outlined,
    activeIcon: Icons.home_rounded,
  ),
  GhostNavItem(
    label: 'Downloads',
    icon: Icons.downloading_outlined,
    activeIcon: Icons.download_for_offline_rounded,
  ),
  GhostNavItem(
    label: 'Browser',
    icon: Icons.public_outlined,
    activeIcon: Icons.public_rounded,
  ),
  GhostNavItem(
    label: 'History',
    icon: Icons.history_outlined,
    activeIcon: Icons.history_rounded,
  ),
  GhostNavItem(
    label: 'Favorites',
    icon: Icons.favorite_outline_rounded,
    activeIcon: Icons.favorite_rounded,
  ),
  GhostNavItem(
    label: 'Settings',
    icon: Icons.tune_outlined,
    activeIcon: Icons.tune_rounded,
  ),
];

/// Floating Liquid Glass Capsule bottom navigation bar.
/// Uses light optical frost (sigma 9) + crystal specular top lip + liquid droplet
/// active indicator; stays ice-cold over our static cached neon bokeh backdrop.
class GhostBottomNavBar extends StatelessWidget {
  final int currentIndex;
  final int activeDownloadsCount;
  final ValueChanged<int> onTap;

  const GhostBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.activeDownloadsCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.45),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
              BoxShadow(
                color: GhostColors.neonPurple.withValues(alpha: 0.22),
                blurRadius: 18,
                spreadRadius: -4,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
              child: Container(
                height: 68,
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  gradient: const LinearGradient(
                    colors: [
                      Color(0x4DFFFFFF), // Bright liquid specular glass top lip
                      Color(0x3D1E133C), // Crystal translucent violet frost
                      Color(0x660D091D), // Translucent obsidian lower curve
                      Color(0x2E22D3EE), // Bottom cyan optical reflection
                    ],
                    stops: [0.0, 0.22, 0.78, 1.0],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.42),
                    width: 1.35,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: List.generate(kGhostNavItems.length, (i) {
                    final item = kGhostNavItems[i];
                    final selected = i == currentIndex;
                    final showBadge = i == 1 && activeDownloadsCount > 0;
                    return Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(22),
                        onTap: () => onTap(i),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOutCubic,
                          padding: const EdgeInsets.symmetric(vertical: 5),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(21),
                            gradient: selected
                                ? LinearGradient(
                                    colors: [
                                      Colors.white.withValues(alpha: 0.34),
                                      GhostColors.neonPurple
                                          .withValues(alpha: 0.36),
                                      GhostColors.neonCyan
                                          .withValues(alpha: 0.28),
                                    ],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  )
                                : null,
                            border: selected
                                ? Border.all(
                                    color: Colors.white.withValues(alpha: 0.58),
                                    width: 1.15,
                                  )
                                : null,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  Icon(
                                    selected ? item.activeIcon : item.icon,
                                    size: 21,
                                    color: selected
                                        ? GhostColors.neonCyan
                                        : GhostColors.textSecondary
                                            .withValues(alpha: 0.78),
                                  ),
                                  if (showBadge)
                                    Positioned(
                                      right: -8,
                                      top: -5,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 4, vertical: 1),
                                        decoration: BoxDecoration(
                                          color: GhostColors.cyberMagenta,
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          '$activeDownloadsCount',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 9,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                item.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: selected
                                      ? GhostColors.textPrimary
                                      : GhostColors.textSecondary
                                          .withValues(alpha: 0.78),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class GhostSideRail extends StatelessWidget {
  final int currentIndex;
  final int activeDownloadsCount;
  final ValueChanged<int> onTap;
  final bool extended;

  const GhostSideRail({
    super.key,
    required this.currentIndex,
    required this.activeDownloadsCount,
    required this.onTap,
    required this.extended,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: extended ? 228 : 84,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xD6120B24), Color(0xE00B0718)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border(
          right: BorderSide(
            color: Colors.white.withValues(alpha: 0.14),
          ),
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 18),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: extended ? 16 : 8),
              child: extended
                  ? const GhostLogo(iconSize: 34, fontSize: 18, showTagline: true)
                  : const GhostLogo(iconSize: 36, fontSize: 0),
            ),
            const SizedBox(height: 24),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                itemCount: kGhostNavItems.length,
                separatorBuilder: (_, _) => const SizedBox(height: 6),
                itemBuilder: (context, i) {
                  final item = kGhostNavItems[i];
                  final selected = i == currentIndex;
                  final showBadge = i == 1 && activeDownloadsCount > 0;
                  return InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => onTap(i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: EdgeInsets.symmetric(
                        horizontal: extended ? 14 : 0,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        gradient: selected
                            ? LinearGradient(
                                colors: [
                                  Colors.white.withValues(alpha: 0.16),
                                  GhostColors.neonPurple.withValues(alpha: 0.30),
                                  GhostColors.neonCyan.withValues(alpha: 0.18),
                                ],
                              )
                            : null,
                        border: selected
                            ? Border.all(
                                color: Colors.white.withValues(alpha: 0.30),
                              )
                            : null,
                      ),
                      child: Row(
                        mainAxisAlignment: extended
                            ? MainAxisAlignment.start
                            : MainAxisAlignment.center,
                        children: [
                          Icon(
                            selected ? item.activeIcon : item.icon,
                            size: 22,
                            color: selected
                                ? GhostColors.neonCyan
                                : GhostColors.textSecondary,
                          ),
                          if (extended) ...[
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                item.label,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: selected
                                      ? GhostColors.textPrimary
                                      : GhostColors.textSecondary,
                                ),
                              ),
                            ),
                            if (showBadge)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(
                                  color: GhostColors.cyberMagenta,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  '$activeDownloadsCount',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            if (extended)
              Padding(
                padding: const EdgeInsets.all(14),
                child: Text(
                  'GHOST v1.0.3 • Mostakim',
                  style: TextStyle(
                    fontSize: 11,
                    color: GhostColors.textMuted.withValues(alpha: 0.8),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
