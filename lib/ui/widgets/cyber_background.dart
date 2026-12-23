import 'dart:async';
import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../../core/theme/ghost_colors.dart';

/// Thermal-optimized Cyberpunk Liquid-Glass Backdrop.
/// - Rich layered neon violet, cyan, and magenta plasma orbs + subtle grid are
///   painted ONCE inside a RepaintBoundary (0% idle GPU load), providing vibrant
///   luminous depth for Liquid Glass cards and the floating glass nav capsule to refract.
/// - Optional floating particles (off by default for coolest thermals, toggleable
///   in Settings) use flat circles with zero MaskFilter.blur passes at ~16 FPS.
class CyberBackground extends StatefulWidget {
  final Widget child;
  final bool enableParticles;
  final double glowIntensity;

  const CyberBackground({
    super.key,
    required this.child,
    this.enableParticles = false,
    this.glowIntensity = 1.0,
  });

  @override
  State<CyberBackground> createState() => _CyberBackgroundState();
}

class _CyberBackgroundState extends State<CyberBackground>
    with WidgetsBindingObserver {
  Timer? _tickTimer;
  double _phase = 0.0;
  bool _appVisible = true;
  late final List<_CyberParticle> _particles;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final rng = math.Random(42);
    _particles = List.generate(14, (index) {
      final isCyan = index % 3 == 0;
      final isMagenta = index % 5 == 0;
      return _CyberParticle(
        x: rng.nextDouble(),
        y: rng.nextDouble(),
        radius: 1.2 + rng.nextDouble() * 1.6,
        speedY: 0.015 + rng.nextDouble() * 0.03,
        driftX: (rng.nextDouble() - 0.5) * 0.03,
        phase: rng.nextDouble() * math.pi * 2,
        color: isMagenta
            ? GhostColors.cyberMagenta
            : (isCyan ? GhostColors.neonCyan : GhostColors.neonPurple),
      );
    });
    _syncTimer();
  }

  @override
  void didUpdateWidget(covariant CyberBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.enableParticles != widget.enableParticles) {
      _syncTimer();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appVisible = state == AppLifecycleState.resumed;
    _syncTimer();
  }

  void _syncTimer() {
    _tickTimer?.cancel();
    _tickTimer = null;
    if (widget.enableParticles && _appVisible) {
      _tickTimer = Timer.periodic(const Duration(milliseconds: 62), (_) {
        if (!mounted) return;
        setState(() {
          _phase = (_phase + 0.004) % 1.0;
        });
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tickTimer?.cancel();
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
          // Static cached neon bokeh + cyber grid (painted once, 0 FPS idle GPU cost)
          RepaintBoundary(
            child: CustomPaint(
              isComplex: true,
              willChange: false,
              painter: _StaticLiquidBackdropPainter(
                glowIntensity: widget.glowIntensity,
              ),
            ),
          ),
          if (widget.enableParticles)
            RepaintBoundary(
              child: CustomPaint(
                willChange: true,
                painter: _LightParticlesPainter(
                  progress: _phase,
                  particles: _particles,
                  glowIntensity: widget.glowIntensity,
                ),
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

class _StaticLiquidBackdropPainter extends CustomPainter {
  final double glowIntensity;
  const _StaticLiquidBackdropPainter({required this.glowIntensity});

  @override
  void paint(Canvas canvas, Size size) {
    final g = glowIntensity.clamp(0.2, 1.5);
    final maxDim = math.max(size.width, size.height);

    // Top-left electric violet liquid light pool
    final violetOrb = Paint()
      ..shader = RadialGradient(
        colors: [
          GhostColors.neonPurple.withValues(alpha: 0.24 * g),
          GhostColors.electricViolet.withValues(alpha: 0.08 * g),
          Colors.transparent,
        ],
        stops: const [0.0, 0.45, 1.0],
      ).createShader(Rect.fromCircle(
        center: Offset(size.width * 0.14, size.height * 0.12),
        radius: maxDim * 0.48,
      ));
    canvas.drawRect(Offset.zero & size, violetOrb);

    // Mid-right cyber magenta highlight for liquid glass color refraction
    final magentaOrb = Paint()
      ..shader = RadialGradient(
        colors: [
          GhostColors.cyberMagenta.withValues(alpha: 0.15 * g),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(
        center: Offset(size.width * 0.90, size.height * 0.42),
        radius: maxDim * 0.36,
      ));
    canvas.drawRect(Offset.zero & size, magentaOrb);

    // Bottom neon cyan refraction orb right behind the floating Liquid Glass nav capsule
    final cyanOrb = Paint()
      ..shader = RadialGradient(
        colors: [
          GhostColors.neonCyan.withValues(alpha: 0.18 * g),
          GhostColors.deepCyan.withValues(alpha: 0.06 * g),
          Colors.transparent,
        ],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(Rect.fromCircle(
        center: Offset(size.width * 0.52, size.height * 0.92),
        radius: maxDim * 0.42,
      ));
    canvas.drawRect(Offset.zero & size, cyanOrb);

    // Subtle cyberpunk coordinate grid
    final gridPaint = Paint()
      ..color = GhostColors.neonPurple.withValues(alpha: 0.045 * g)
      ..strokeWidth = 0.65;
    const gridStep = 56.0;
    for (double x = 0; x < size.width; x += gridStep) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += gridStep) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _StaticLiquidBackdropPainter oldDelegate) =>
      oldDelegate.glowIntensity != glowIntensity;
}

class _LightParticlesPainter extends CustomPainter {
  final double progress;
  final List<_CyberParticle> particles;
  final double glowIntensity;

  const _LightParticlesPainter({
    required this.progress,
    required this.particles,
    required this.glowIntensity,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final g = glowIntensity.clamp(0.2, 1.5);
    final angle = progress * math.pi * 2;
    final haloPaint = Paint();
    final corePaint = Paint();

    for (final p in particles) {
      final dy = (p.y - progress * p.speedY * 4.0) % 1.0;
      final normY = dy < 0 ? dy + 1.0 : dy;
      final dx = (p.x + math.sin(angle + p.phase) * p.driftX) % 1.0;
      final normX = dx < 0 ? dx + 1.0 : dx;

      final pos = Offset(normX * size.width, normY * size.height);
      final twinkle = 0.4 + 0.6 * (0.5 + 0.5 * math.sin(angle * 2 + p.phase));

      haloPaint.color = p.color.withValues(alpha: 0.16 * twinkle * g);
      canvas.drawCircle(pos, p.radius * 2.3, haloPaint);

      corePaint.color = p.color.withValues(alpha: 0.8 * twinkle);
      canvas.drawCircle(pos, p.radius, corePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _LightParticlesPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.glowIntensity != glowIntensity;
}
