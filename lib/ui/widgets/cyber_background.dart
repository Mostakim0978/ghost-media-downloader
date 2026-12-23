import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../../core/theme/ghost_colors.dart';

class CyberBackground extends StatefulWidget {
  final Widget child;
  final bool enableParticles;
  final double glowIntensity;

  const CyberBackground({
    super.key,
    required this.child,
    this.enableParticles = true,
    this.glowIntensity = 1.0,
  });

  @override
  State<CyberBackground> createState() => _CyberBackgroundState();
}

class _CyberBackgroundState extends State<CyberBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<_CyberParticle> _particles;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 22),
    )..repeat();

    final rng = math.Random(42);
    _particles = List.generate(34, (index) {
      final isCyan = index % 3 == 0;
      final isMagenta = index % 7 == 0;
      return _CyberParticle(
        x: rng.nextDouble(),
        y: rng.nextDouble(),
        radius: 1.0 + rng.nextDouble() * 2.2,
        speedY: 0.04 + rng.nextDouble() * 0.11,
        driftX: (rng.nextDouble() - 0.5) * 0.05,
        phase: rng.nextDouble() * math.pi * 2,
        color: isMagenta
            ? GhostColors.cyberMagenta
            : (isCyan ? GhostColors.neonCyan : GhostColors.neonPurple),
      );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: GhostColors.backgroundGradient,
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (widget.enableParticles)
            RepaintBoundary(
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  return CustomPaint(
                    painter: _CyberParticlesPainter(
                      progress: _controller.value,
                      particles: _particles,
                      glowIntensity: widget.glowIntensity,
                    ),
                  );
                },
              ),
            )
          else
            CustomPaint(
              painter: _StaticCyberGlowPainter(
                glowIntensity: widget.glowIntensity,
              ),
            ),
          widget.child,
        ],
      ),
    );
  }
}

class _CyberParticle {
  final double x;
  final double y;
  final double radius;
  final double speedY;
  final double driftX;
  final double phase;
  final Color color;

  const _CyberParticle({
    required this.x,
    required this.y,
    required this.radius,
    required this.speedY,
    required this.driftX,
    required this.phase,
    required this.color,
  });
}

class _StaticCyberGlowPainter extends CustomPainter {
  final double glowIntensity;
  const _StaticCyberGlowPainter({required this.glowIntensity});

  @override
  void paint(Canvas canvas, Size size) {
    final g = glowIntensity.clamp(0.2, 1.5);
    final topOrb = Paint()
      ..shader = RadialGradient(
        colors: [
          GhostColors.neonPurple.withValues(alpha: 0.14 * g),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(
        center: Offset(size.width * 0.15, size.height * 0.12),
        radius: size.width * 0.55,
      ));
    canvas.drawRect(Offset.zero & size, topOrb);

    final bottomOrb = Paint()
      ..shader = RadialGradient(
        colors: [
          GhostColors.neonCyan.withValues(alpha: 0.10 * g),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(
        center: Offset(size.width * 0.88, size.height * 0.82),
        radius: size.width * 0.55,
      ));
    canvas.drawRect(Offset.zero & size, bottomOrb);
  }

  @override
  bool shouldRepaint(covariant _StaticCyberGlowPainter oldDelegate) =>
      oldDelegate.glowIntensity != glowIntensity;
}

class _CyberParticlesPainter extends CustomPainter {
  final double progress;
  final List<_CyberParticle> particles;
  final double glowIntensity;

  const _CyberParticlesPainter({
    required this.progress,
    required this.particles,
    required this.glowIntensity,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final g = glowIntensity.clamp(0.2, 1.5);
    final angle = progress * math.pi * 2;

    // Soft drifting ambient neon plasma orbs
    final orb1Center = Offset(
      size.width * (0.16 + 0.05 * math.sin(angle)),
      size.height * (0.14 + 0.04 * math.cos(angle)),
    );
    final orb1 = Paint()
      ..shader = RadialGradient(
        colors: [
          GhostColors.neonPurple.withValues(alpha: 0.17 * g),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(
        center: orb1Center,
        radius: math.max(size.width, size.height) * 0.45,
      ));
    canvas.drawRect(Offset.zero & size, orb1);

    final orb2Center = Offset(
      size.width * (0.86 + 0.04 * math.cos(angle)),
      size.height * (0.78 + 0.05 * math.sin(angle)),
    );
    final orb2 = Paint()
      ..shader = RadialGradient(
        colors: [
          GhostColors.neonCyan.withValues(alpha: 0.12 * g),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(
        center: orb2Center,
        radius: math.max(size.width, size.height) * 0.42,
      ));
    canvas.drawRect(Offset.zero & size, orb2);

    // Subtle cyberpunk grid lines
    final gridPaint = Paint()
      ..color = GhostColors.neonPurple.withValues(alpha: 0.045 * g)
      ..strokeWidth = 0.7;
    const gridStep = 48.0;
    for (double x = 0; x < size.width; x += gridStep) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += gridStep) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // Floating luminous particles
    for (final p in particles) {
      final dy = (p.y - progress * p.speedY * 3.0) % 1.0;
      final normY = dy < 0 ? dy + 1.0 : dy;
      final dx = (p.x + math.sin(angle + p.phase) * p.driftX) % 1.0;
      final normX = dx < 0 ? dx + 1.0 : dx;

      final pos = Offset(normX * size.width, normY * size.height);
      final twinkle = 0.35 + 0.65 * (0.5 + 0.5 * math.sin(angle * 2 + p.phase));

      final halo = Paint()
        ..color = p.color.withValues(alpha: 0.22 * twinkle * g)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
      canvas.drawCircle(pos, p.radius * 2.4, halo);

      final core = Paint()
        ..color = p.color.withValues(alpha: 0.85 * twinkle);
      canvas.drawCircle(pos, p.radius, core);
    }
  }

  @override
  bool shouldRepaint(covariant _CyberParticlesPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.glowIntensity != glowIntensity;
}
