import 'dart:async';
import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../../core/theme/ghost_colors.dart';

/// Thermal-optimized Anime Cyberpunk background.
/// - Static gradient, neon plasma orbs, and grid are painted ONCE inside a
///   RepaintBoundary (0 GPU cost on idle frames).
/// - Optional floating particles use lightweight flat circles (zero MaskFilter.blur
///   passes) throttled to ~18 FPS and pause automatically when app is backgrounded.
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
      // ~16 FPS lightweight drift — imperceptibly smooth while keeping phone ice-cold.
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
          // Static cached neon aura + cyber grid (painted once, zero per-frame GPU load)
          RepaintBoundary(
            child: CustomPaint(
              isComplex: true,
              willChange: false,
              painter: _StaticCyberBackdropPainter(
                glowIntensity: widget.glowIntensity,
              ),
            ),
          ),
          // Ultra-lightweight flat particle dots (no blur shaders)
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

class _StaticCyberBackdropPainter extends CustomPainter {
  final double glowIntensity;
  const _StaticCyberBackdropPainter({required this.glowIntensity});

  @override
  void paint(Canvas canvas, Size size) {
    final g = glowIntensity.clamp(0.2, 1.5);
    final maxDim = math.max(size.width, size.height);

    final topOrb = Paint()
      ..shader = RadialGradient(
        colors: [
          GhostColors.neonPurple.withValues(alpha: 0.16 * g),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(
        center: Offset(size.width * 0.16, size.height * 0.14),
        radius: maxDim * 0.48,
      ));
    canvas.drawRect(Offset.zero & size, topOrb);

    final bottomOrb = Paint()
      ..shader = RadialGradient(
        colors: [
          GhostColors.neonCyan.withValues(alpha: 0.11 * g),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(
        center: Offset(size.width * 0.86, size.height * 0.80),
        radius: maxDim * 0.44,
      ));
    canvas.drawRect(Offset.zero & size, bottomOrb);

    final gridPaint = Paint()
      ..color = GhostColors.neonPurple.withValues(alpha: 0.04 * g)
      ..strokeWidth = 0.7;
    const gridStep = 56.0;
    for (double x = 0; x < size.width; x += gridStep) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += gridStep) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _StaticCyberBackdropPainter oldDelegate) =>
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

      // Lightweight soft outer ring (no Gaussian MaskFilter.blur!)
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
