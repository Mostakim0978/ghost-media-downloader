import 'package:material_ui/material_ui.dart';
import '../../core/theme/ghost_colors.dart';

/// GPU-friendly frosted glass card (uses layered translucent gradients &
/// luminous neon borders instead of expensive live BackdropFilter framebuffer blurs).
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
    this.blurBackground = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveBorder = borderColor ??
        GhostColors.neonPurple.withValues(alpha: highlightGlow ? 0.55 : 0.25);

    Widget body = Container(
      padding: padding,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xE01B1334), Color(0xD9100B22)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: effectiveBorder,
          width: highlightGlow ? 1.2 : 1,
        ),
        boxShadow: highlightGlow
            ? [
                BoxShadow(
                  color: GhostColors.neonPurple.withValues(alpha: 0.20),
                  blurRadius: 16,
                  spreadRadius: -2,
                ),
              ]
            : const [
                BoxShadow(
                  color: Color(0x40000000),
                  blurRadius: 10,
                  offset: Offset(0, 4),
                ),
              ],
      ),
      child: child,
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
