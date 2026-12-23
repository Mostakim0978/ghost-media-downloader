import 'dart:ui';
import 'package:material_ui/material_ui.dart';
import '../../core/theme/ghost_colors.dart';

class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;
  final Color? borderColor;
  final bool highlightGlow;
  final bool blurBackground;
  final VoidCallback? onTap;

  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin,
    this.borderRadius = 18,
    this.borderColor,
    this.highlightGlow = false,
    this.blurBackground = true,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveBorder =
        borderColor ?? GhostColors.neonPurple.withValues(alpha: highlightGlow ? 0.55 : 0.24);

    final content = Container(
      padding: padding,
      decoration: BoxDecoration(
        gradient: GhostColors.cardSurfaceGradient,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: effectiveBorder, width: highlightGlow ? 1.25 : 1),
        boxShadow: highlightGlow
            ? [
                BoxShadow(
                  color: GhostColors.neonPurple.withValues(alpha: 0.22),
                  blurRadius: 20,
                  spreadRadius: -2,
                ),
                BoxShadow(
                  color: GhostColors.neonCyan.withValues(alpha: 0.12),
                  blurRadius: 24,
                  offset: const Offset(4, 4),
                ),
              ]
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.28),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
      ),
      child: child,
    );

    Widget body = ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: blurBackground
          ? BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
              child: content,
            )
          : content,
    );

    if (onTap != null) {
      body = Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(borderRadius),
          splashColor: GhostColors.neonCyan.withValues(alpha: 0.14),
          highlightColor: GhostColors.neonPurple.withValues(alpha: 0.08),
          onTap: onTap,
          child: body,
        ),
      );
    }

    if (margin != null) {
      return Padding(padding: margin!, child: body);
    }
    return body;
  }
}
