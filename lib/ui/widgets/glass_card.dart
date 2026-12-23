import 'dart:ui';
import 'package:material_ui/material_ui.dart';
import '../../core/theme/ghost_colors.dart';

/// Thermal-safe Liquid Glass card.
/// Combines optical specular top-edge sheen + prismatic dual-tone curved glass
/// rim (zero blur cost) with optional light optical frost (sigma 7) on key hero
/// cards over the static neon backdrop.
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
    this.borderRadius = 20,
    this.borderColor,
    this.highlightGlow = false,
    this.blurBackground = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final useFrost = blurBackground || highlightGlow;

    final inner = CustomPaint(
      foregroundPainter: _LiquidGlassRimPainter(
        borderRadius: borderRadius,
        accentBorder: borderColor,
        highlighted: highlightGlow,
      ),
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(borderRadius),
          // Multi-stop translucent Liquid Glass body with top specular light sheen
          gradient: LinearGradient(
            colors: useFrost
                ? const [
                    Color(0x36FFFFFF), // Subtle crystal top-left light catch
                    Color(0x521E153A), // Translucent liquid violet lens
                    Color(0x8A110C22), // Deep obsidian glass base
                    Color(0x40162738), // Subtle bottom cyan bounce
                  ]
                : const [
                    Color(0x22FFFFFF),
                    Color(0xB81B1234),
                    Color(0xC80F0A20),
                    Color(0xA6121A2C),
                  ],
            stops: const [0.0, 0.22, 0.78, 1.0],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: child,
      ),
    );

    Widget surface = ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: useFrost
          ? BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 7, sigmaY: 7),
              child: inner,
            )
          : inner,
    );

    if (onTap != null) {
      surface = Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(borderRadius),
          splashColor: GhostColors.neonCyan.withValues(alpha: 0.16),
          highlightColor: Colors.white.withValues(alpha: 0.06),
          onTap: onTap,
          child: surface,
        ),
      );
    }

    final wrapped = Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: highlightGlow
            ? [
                BoxShadow(
                  color: GhostColors.neonPurple.withValues(alpha: 0.22),
                  blurRadius: 18,
                  spreadRadius: -3,
                ),
                BoxShadow(
                  color: GhostColors.neonCyan.withValues(alpha: 0.10),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ]
            : const [
                BoxShadow(
                  color: Color(0x38000000),
                  blurRadius: 12,
                  offset: Offset(0, 5),
                ),
              ],
      ),
      child: surface,
    );

    return wrapped;
  }
}

class _LiquidGlassRimPainter extends CustomPainter {
  final double borderRadius;
  final Color? accentBorder;
  final bool highlighted;

  const _LiquidGlassRimPainter({
    required this.borderRadius,
    this.accentBorder,
    required this.highlighted,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(0.6),
      Radius.circular(borderRadius),
    );

    // Prismatic Liquid Glass edge: bright crystal highlight top-left -> violet -> cyan bottom-right
    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = highlighted ? 1.35 : 1.05
      ..shader = LinearGradient(
        colors: accentBorder != null
            ? [
                Colors.white.withValues(alpha: 0.45),
                accentBorder!.withValues(alpha: 0.7),
                accentBorder!.withValues(alpha: 0.28),
                GhostColors.neonCyan.withValues(alpha: 0.45),
              ]
            : [
                Colors.white.withValues(alpha: highlighted ? 0.55 : 0.34),
                GhostColors.neonCyan.withValues(alpha: highlighted ? 0.52 : 0.26),
                GhostColors.neonPurple.withValues(alpha: highlighted ? 0.48 : 0.24),
                GhostColors.cyberMagenta.withValues(alpha: highlighted ? 0.35 : 0.16),
              ],
        stops: const [0.0, 0.32, 0.68, 1.0],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(rect);

    canvas.drawRRect(rrect, rimPaint);

    // Delicate inner top glass specular reflection streak
    final specularY = 1.6;
    final insetX = borderRadius.clamp(12.0, size.width * 0.25);
    if (size.width > insetX * 2 + 8) {
      final sheenPaint = Paint()
        ..strokeWidth = 1.1
        ..shader = LinearGradient(
          colors: [
            Colors.transparent,
            Colors.white.withValues(alpha: highlighted ? 0.42 : 0.24),
            Colors.transparent,
          ],
        ).createShader(Rect.fromLTWH(insetX, 0, size.width - insetX * 2, 3));
      canvas.drawLine(
        Offset(insetX, specularY),
        Offset(size.width - insetX, specularY),
        sheenPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _LiquidGlassRimPainter oldDelegate) =>
      oldDelegate.borderRadius != borderRadius ||
      oldDelegate.accentBorder != accentBorder ||
      oldDelegate.highlighted != highlighted;
}
