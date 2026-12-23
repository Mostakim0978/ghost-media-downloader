import 'dart:ui';
import 'package:material_ui/material_ui.dart';
import '../../core/theme/ghost_colors.dart';

/// Authentic iOS-inspired Cyberpunk Liquid Glass card.
/// - Crystal-clear translucent liquid glass body (lets background neon orbs
///   visibly glow & frost through the glass!)
/// - Luminous top-left liquid specular highlight + curved top inner sheen
/// - Prismatic dual-tone crystal border (white/cyan -> violet/magenta)
/// - Thermal-safe: uses BackdropFilter(sigma 10) cleanly over our 0 FPS static
///   backdrop, keeping GPU load minimal and phone cool!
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
    this.borderRadius = 22,
    this.borderColor,
    this.highlightGlow = false,
    this.blurBackground = true,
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
          // Clear, luminous Liquid Glass body (translucent, never opaque black!)
          gradient: LinearGradient(
            colors: useFrost
                ? const [
                    Color(0x3DFFFFFF), // Bright liquid specular top-left catch
                    Color(0x28A855F7), // Clear violet glass refraction
                    Color(0x4A120B26), // Translucent obsidian glass body
                    Color(0x2622D3EE), // Cyan lower-right optical bounce
                  ]
                : const [
                    Color(0x30FFFFFF),
                    Color(0x38201440),
                    Color(0x6E120C24),
                    Color(0x2E193044),
                  ],
            stops: const [0.0, 0.24, 0.72, 1.0],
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
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: inner,
            )
          : inner,
    );

    if (onTap != null) {
      surface = Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(borderRadius),
          splashColor: GhostColors.neonCyan.withValues(alpha: 0.18),
          highlightColor: Colors.white.withValues(alpha: 0.08),
          onTap: onTap,
          child: surface,
        ),
      );
    }

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: highlightGlow
            ? [
                BoxShadow(
                  color: GhostColors.neonPurple.withValues(alpha: 0.24),
                  blurRadius: 20,
                  spreadRadius: -4,
                ),
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.35),
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                ),
              ]
            : const [
                BoxShadow(
                  color: Color(0x38000000),
                  blurRadius: 12,
                  offset: Offset(0, 6),
                ),
              ],
      ),
      child: surface,
    );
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
      rect.deflate(0.75),
      Radius.circular(borderRadius),
    );

    // Signature Liquid Glass outer crystal bezel
    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = highlighted ? 1.5 : 1.2
      ..shader = LinearGradient(
        colors: accentBorder != null
            ? [
                Colors.white.withValues(alpha: 0.72),
                accentBorder!.withValues(alpha: 0.75),
                Colors.white.withValues(alpha: 0.15),
                GhostColors.neonCyan.withValues(alpha: 0.60),
              ]
            : [
                Colors.white.withValues(alpha: highlighted ? 0.78 : 0.56),
                GhostColors.neonCyan.withValues(alpha: highlighted ? 0.62 : 0.38),
                Colors.white.withValues(alpha: 0.12),
                GhostColors.neonPurple.withValues(alpha: highlighted ? 0.58 : 0.35),
              ],
        stops: const [0.0, 0.28, 0.65, 1.0],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(rect);

    canvas.drawRRect(rrect, rimPaint);

    // Top curved liquid glare reflection bar
    final insetX = borderRadius.clamp(14.0, size.width * 0.22);
    if (size.width > insetX * 2 + 12) {
      final sheenPaint = Paint()
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(
          colors: [
            Colors.transparent,
            Colors.white.withValues(alpha: highlighted ? 0.62 : 0.40),
            GhostColors.neonCyan.withValues(alpha: highlighted ? 0.42 : 0.22),
            Colors.transparent,
          ],
        ).createShader(Rect.fromLTWH(insetX, 0, size.width - insetX * 2, 4));
      canvas.drawLine(
        Offset(insetX, 2.2),
        Offset(size.width - insetX, 2.2),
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
