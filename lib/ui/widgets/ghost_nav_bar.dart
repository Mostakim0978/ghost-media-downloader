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
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: Container(
              height: 66,
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xD9110B22),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: GhostColors.neonPurple.withValues(alpha: 0.35),
                ),
                boxShadow: [
                  BoxShadow(
                    color: GhostColors.neonPurple.withValues(alpha: 0.22),
                    blurRadius: 20,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: List.generate(kGhostNavItems.length, (i) {
                  final item = kGhostNavItems[i];
                  final selected = i == currentIndex;
                  final showBadge = i == 1 && activeDownloadsCount > 0;
                  return Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => onTap(i),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutCubic,
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(15),
                          gradient: selected
                              ? LinearGradient(
                                  colors: [
                                    GhostColors.neonPurple.withValues(alpha: 0.32),
                                    GhostColors.neonCyan.withValues(alpha: 0.22),
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                )
                              : null,
                          border: selected
                              ? Border.all(
                                  color: GhostColors.neonCyan.withValues(alpha: 0.45),
                                  width: 1,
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
                                      : GhostColors.textMuted,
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
                                        borderRadius: BorderRadius.circular(8),
                                        boxShadow: [
                                          BoxShadow(
                                            color: GhostColors.cyberMagenta
                                                .withValues(alpha: 0.6),
                                            blurRadius: 6,
                                          ),
                                        ],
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
                                    : GhostColors.textMuted,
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
        color: const Color(0xCC0D081B),
        border: Border(
          right: BorderSide(
            color: GhostColors.neonPurple.withValues(alpha: 0.25),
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
                                  GhostColors.neonPurple.withValues(alpha: 0.32),
                                  GhostColors.neonCyan.withValues(alpha: 0.16),
                                ],
                              )
                            : null,
                        border: selected
                            ? Border.all(
                                color: GhostColors.neonCyan.withValues(alpha: 0.5),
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
                  'GHOST v1.0 • Mostakim',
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
