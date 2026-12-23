import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../../core/theme/ghost_colors.dart';

class CyberLoader extends StatefulWidget {
  final double size;
  final String? label;

  const CyberLoader({
    super.key,
    this.size = 48,
    this.label,
  });

  @override
  State<CyberLoader> createState() => _CyberLoaderState();
}

class _CyberLoaderState extends State<CyberLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedBuilder(
          animation: _ctrl,
          builder: (context, _) {
            return SizedBox(
              width: widget.size,
              height: widget.size,
              child: CustomPaint(
                painter: _CyberOrbitPainter(progress: _ctrl.value),
              ),
            );
          },
        ),
        if (widget.label != null) ...[
          const SizedBox(height: 12),
          Text(
            widget.label!,
            style: const TextStyle(
              color: GhostColors.textSecondary,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ],
    );
  }
}

class _CyberOrbitPainter extends CustomPainter {
  final double progress;
  const _CyberOrbitPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerRadius = size.width / 2 - 3;
    final innerRadius = outerRadius * 0.65;
    final angle = progress * math.pi * 2;

    final trackPaint = Paint()
      ..color = GhostColors.neonPurple.withValues(alpha: 0.16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas.drawCircle(center, outerRadius, trackPaint);

    final outerArc = Paint()
      ..shader = const SweepGradient(
        colors: [
          Colors.transparent,
          GhostColors.neonPurple,
          GhostColors.neonCyan,
        ],
      ).createShader(Rect.fromCircle(center: center, radius: outerRadius))
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 3.2;

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    canvas.drawArc(
      Rect.fromCircle(center: Offset.zero, radius: outerRadius),
      0,
      math.pi * 1.35,
      false,
      outerArc,
    );
    canvas.restore();

    final innerArc = Paint()
      ..color = GhostColors.cyberMagenta
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.4;

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-angle * 1.4);
    canvas.drawArc(
      Rect.fromCircle(center: Offset.zero, radius: innerRadius),
      0,
      math.pi * 0.9,
      false,
      innerArc,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CyberOrbitPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class NeonProgressBar extends StatelessWidget {
  final double? value; // null = indeterminate live stream shimmer
  final double height;
  final Color? color;

  const NeonProgressBar({
    super.key,
    required this.value,
    this.height = 6,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(height);
    if (value == null) {
      return ClipRRect(
        borderRadius: radius,
        child: LinearProgressIndicator(
          minHeight: height,
          backgroundColor: GhostColors.twilightSurface,
          valueColor: AlwaysStoppedAnimation<Color>(
            color ?? GhostColors.neonCyan,
          ),
        ),
      );
    }

    final clamped = value!.clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: radius,
      child: Container(
        height: height,
        width: double.infinity,
        color: GhostColors.twilightSurface,
        child: FractionallySizedBox(
          alignment: Alignment.centerLeft,
          widthFactor: clamped,
          child: Container(
            decoration: BoxDecoration(
              gradient: color != null
                  ? LinearGradient(colors: [color!, GhostColors.neonCyan])
                  : GhostColors.rgbAccentGradient,
              borderRadius: radius,
              boxShadow: [
                BoxShadow(
                  color: (color ?? GhostColors.neonCyan).withValues(alpha: 0.6),
                  blurRadius: 8,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
