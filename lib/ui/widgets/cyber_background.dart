import 'dart:async';
import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../../core/theme/ghost_colors.dart';

/// Thermal-safe Cyberpunk Liquid-Glass Backdrop.
/// Renders rich, high-contrast neon violet, cyan, and magenta plasma light orbs
/// ONCE inside a cached RepaintBoundary (0 FPS / 0% idle GPU load!) so the
/// translucent Liquid Glass cards & floating nav capsule refract vibrant neon
/// depth without heating the phone.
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
    _particles = List.generate(12, (index) {
      final isCyan = index % 3 == 0;
      final isMagenta = index % 5 == 0;
      return _CyberParticle(
        x: rng.nextDouble(),
        y: rng.nextDouble(),
        radius: 1.2 + rng.nextDouble() * 1.5,
        speedY: 0.014 + rng.nextDouble() * 0.025,
        driftX: (rng.nextDouble() - 0.5) * 0.025,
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
      _tickTimer = Timer.periodic(const Duration(milliseconds: 70), (_) {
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
        gradient: LinearGradient(
          colors: [Color(0xFF06040E), Color(0xFF0E0820), Color(0xFF090616)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Static cached neon refraction spheres (painted ONCE -> 0% idle GPU heat!)
          RepaintBoundary(
            child: CustomPaint(
              isComplex: true,
              willChange: false,
              painter: _LiquidRefractionBackdropPainter(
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

class _LiquidRefractionBackdropPainter extends CustomPainter {
  final double glowIntensity;
  const _LiquidRefractionBackdropPainter({required this.glowIntensity});

  @override
  void paint(Canvas canvas, Size size) {
    final g = glowIntensity.clamp(0.3, 1.4);
    final minDim = math.min(size.width, size.height);

    // 1. Vibrant violet liquid orb behind top hero Liquid Glass card
    final topViolet = Paint()
      ..shader = RadialGradient(
        colors: [
          GhostColors.neonPurple.withValues(alpha: 0.42 * g),
          GhostColors.electricViolet.withValues(alpha: 0.16 * g),
          Colors.transparent,
        ],
        stops: const [0.0, 0.45, 1.0],
      ).createShader(Rect.fromCircle(
        center: Offset(size.width * 0.15, size.height * 0.16),
        radius: minDim * 0.65,
      ));
    canvas.drawRect(Offset.zero & size, topViolet);

    // 2. Electric cyan orb right-center for visible refraction through glass cards
    final midCyan = Paint()
      ..shader = RadialGradient(
        colors: [
          GhostColors.neonCyan.withValues(alpha: 0.34 * g),
          GhostColors.deepCyan.withValues(alpha: 0.12 * g),
          Colors.transparent,
        ],
        stops: const [0.0, 0.48, 1.0],
      ).createShader(Rect.fromCircle(
        center: Offset(size.width * 0.88, size.height * 0.36),
        radius: minDim * 0.56,
      ));
    canvas.drawRect(Offset.zero & size, midCyan);

    // 3. Cyber magenta liquid glow lower-left
    final lowerMagenta = Paint()
      ..shader = RadialGradient(
        colors: [
          GhostColors.cyberMagenta.withValues(alpha: 0.28 * g),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(
        center: Offset(size.width * 0.18, size.height * 0.78),
        radius: minDim * 0.52,
      ));
    canvas.drawRect(Offset.zero & size, lowerMagenta);

    // 4. Cyan-violet luminous bar behind floating Liquid Glass bottom nav
    final bottomGlow = Paint()
      ..shader = RadialGradient(
        colors: [
          GhostColors.neonCyan.withValues(alpha: 0.28 * g),
          GhostColors.neonPurple.withValues(alpha: 0.12 * g),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(
        center: Offset(size.width * 0.62, size.height * 0.94),
        radius: minDim * 0.48,
      ));
    canvas.drawRect(Offset.zero & size, bottomGlow);

    // Delicate geometric grid lines that bend/blur visibly behind frosted Liquid Glass
    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.04 * g)
      ..strokeWidth = 0.65;
    const gridStep = 48.0;
    for (double x = 0; x < size.width; x += gridStep) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += gridStep) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _LiquidRefractionBackdropPainter oldDelegate) =>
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
      canvas.drawCircle(pos, p.radius * 2.2, haloPaint);

      corePaint.color = p.color.withValues(alpha: 0.8 * twinkle);
      canvas.drawCircle(pos, p.radius, corePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _LightParticlesPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.glowIntensity != glowIntensity;
}
