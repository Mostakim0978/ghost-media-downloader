import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/ghost_colors.dart';

enum MascotMood { idle, analyzing, downloading, ready, error }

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
    with TickerProviderStateMixin {
  late final AnimationController _floatCtrl;
  late final AnimationController _ringCtrl;

  @override
  void initState() {
    super.initState();
    _floatCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..repeat(reverse: true);
    _ringCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 7),
    )..repeat();
  }

  @override
  void dispose() {
    _floatCtrl.dispose();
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

    final avatar = AnimatedBuilder(
      animation: Listenable.merge([_floatCtrl, _ringCtrl]),
      builder: (context, child) {
        final dy = math.sin(_floatCtrl.value * math.pi) * -5.0;
        return Transform.translate(
          offset: Offset(0, dy),
          child: SizedBox(
            width: widget.size + 16,
            height: widget.size + 16,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Rotating cyberpunk neon halo
                Transform.rotate(
                  angle: _ringCtrl.value * math.pi * 2,
                  child: Container(
                    width: widget.size + 12,
                    height: widget.size + 12,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: SweepGradient(
                        colors: [
                          ringColor,
                          GhostColors.neonPurple,
                          Colors.transparent,
                          GhostColors.neonCyan,
                          ringColor,
                        ],
                      ),
                    ),
                  ),
                ),
                // Inner cutout
                Container(
                  width: widget.size + 6,
                  height: widget.size + 6,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: GhostColors.deepObsidian,
                    boxShadow: [
                      BoxShadow(
                        color: ringColor.withValues(alpha: 0.35),
                        blurRadius: 18,
                      ),
                    ],
                  ),
                ),
                // Original anime girl mascot portrait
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
                // Live indicator dot
                Positioned(
                  right: 6,
                  bottom: 8,
                  child: Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: ringColor,
                      border: Border.all(
                        color: GhostColors.deepObsidian,
                        width: 2.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: ringColor.withValues(alpha: 0.7),
                          blurRadius: 8,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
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
            color: GhostColors.twilightSurface.withValues(alpha: 0.85),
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
