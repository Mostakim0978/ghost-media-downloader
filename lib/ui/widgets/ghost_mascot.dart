import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/ghost_colors.dart';

enum MascotMood { idle, analyzing, downloading, ready, error }

/// Original cyberpunk anime mascot widget.
/// Keeps idle frames at 0 FPS GPU load and animates its neon cyber-ring
/// ONLY while actively analyzing or downloading to prevent phone heating.
class GhostMascotWidget extends StatefulWidget {
  final double size;
  final MascotMood mood;
  final String? statusText;
  final bool compact;

  const GhostMascotWidget({
    super.key,
    this.size = 104,
    this.mood = MascotMood.idle,
    this.statusText,
    this.compact = false,
  });

  @override
  State<GhostMascotWidget> createState() => _GhostMascotWidgetState();
}

class _GhostMascotWidgetState extends State<GhostMascotWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ringCtrl;

  bool get _shouldAnimate =>
      widget.mood == MascotMood.analyzing ||
      widget.mood == MascotMood.downloading;

  @override
  void initState() {
    super.initState();
    _ringCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    );
    if (_shouldAnimate) {
      _ringCtrl.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant GhostMascotWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_shouldAnimate && !_ringCtrl.isAnimating) {
      _ringCtrl.repeat();
    } else if (!_shouldAnimate && _ringCtrl.isAnimating) {
      _ringCtrl.stop();
    }
  }

  @override
  void dispose() {
    _ringCtrl.dispose();
    super.dispose();
  }

  Color get _moodColor {
    switch (widget.mood) {
      case MascotMood.idle:
        return GhostColors.neonCyan;
      case MascotMood.analyzing:
        return GhostColors.neonPurple;
      case MascotMood.downloading:
        return GhostColors.cyberMagenta;
      case MascotMood.ready:
        return GhostColors.success;
      case MascotMood.error:
        return GhostColors.error;
    }
  }

  String get _defaultCaption {
    switch (widget.mood) {
      case MascotMood.idle:
        return 'Drop a link — ready to capture.';
      case MascotMood.analyzing:
        return 'Scanning media streams...';
      case MascotMood.downloading:
        return 'High-speed transfer active!';
      case MascotMood.ready:
        return 'Streams locked & ready!';
      case MascotMood.error:
        return 'Signal interrupted — check link.';
    }
  }

  @override
  Widget build(BuildContext context) {
    final ringColor = _moodColor;

    final staticRing = Container(
      width: widget.size + 10,
      height: widget.size + 10,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: SweepGradient(
          colors: [
            ringColor,
            GhostColors.neonPurple,
            GhostColors.cyberMagenta,
            GhostColors.neonCyan,
            ringColor,
          ],
        ),
      ),
    );

    final avatar = RepaintBoundary(
      child: SizedBox(
        width: widget.size + 14,
        height: widget.size + 14,
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (_shouldAnimate)
              AnimatedBuilder(
                animation: _ringCtrl,
                child: staticRing,
                builder: (_, child) => Transform.rotate(
                  angle: _ringCtrl.value * math.pi * 2,
                  child: child,
                ),
              )
            else
              staticRing,
            Container(
              width: widget.size + 5,
              height: widget.size + 5,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: GhostColors.deepObsidian,
                boxShadow: [
                  BoxShadow(
                    color: ringColor.withValues(alpha: 0.28),
                    blurRadius: 12,
                  ),
                ],
              ),
            ),
            ClipOval(
              child: SizedBox(
                width: widget.size,
                height: widget.size,
                child: Image.asset(
                  AppConstants.mascotAsset,
                  fit: BoxFit.cover,
                ),
              ),
            ),
            Positioned(
              right: 5,
              bottom: 6,
              child: Container(
                width: 13,
                height: 13,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: ringColor,
                  border: Border.all(
                    color: GhostColors.deepObsidian,
                    width: 2.2,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    if (widget.compact) {
      return avatar;
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        avatar,
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            color: GhostColors.twilightSurface.withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: ringColor.withValues(alpha: 0.45)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.auto_awesome_rounded, size: 13, color: ringColor),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  widget.statusText ?? _defaultCaption,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: GhostColors.textPrimary.withValues(alpha: 0.92),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
