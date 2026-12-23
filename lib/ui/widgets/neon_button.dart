import 'package:material_ui/material_ui.dart';
import '../../core/theme/ghost_colors.dart';

class NeonButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool loading;
  final bool secondary;
  final bool compact;
  final Color? accentColor;

  const NeonButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.loading = false,
    this.secondary = false,
    this.compact = false,
    this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final disabled = onPressed == null || loading;
    final height = compact ? 42.0 : 48.0;
    final radius = BorderRadius.circular(14);

    if (secondary) {
      final accent = accentColor ?? GhostColors.neonCyan;
      return SizedBox(
        height: height,
        child: OutlinedButton(
          onPressed: disabled ? null : onPressed,
          style: OutlinedButton.styleFrom(
            foregroundColor: accent,
            side: BorderSide(
              color: disabled
                  ? GhostColors.textMuted.withValues(alpha: 0.3)
                  : accent.withValues(alpha: 0.55),
            ),
            backgroundColor: accent.withValues(alpha: 0.08),
            shape: RoundedRectangleBorder(borderRadius: radius),
            padding: EdgeInsets.symmetric(horizontal: compact ? 14 : 18),
          ),
          child: _buildInner(accent),
        ),
      );
    }

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 180),
      opacity: disabled ? 0.55 : 1.0,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          gradient: accentColor != null
              ? LinearGradient(colors: [accentColor!, GhostColors.neonPurple])
              : GhostColors.primaryGradient,
          borderRadius: radius,
          boxShadow: disabled
              ? null
              : [
                  BoxShadow(
                    color: GhostColors.neonPurple.withValues(alpha: 0.4),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                  BoxShadow(
                    color: GhostColors.neonCyan.withValues(alpha: 0.25),
                    blurRadius: 18,
                    offset: const Offset(4, 2),
                  ),
                ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: radius,
            onTap: disabled ? null : onPressed,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: compact ? 14 : 20),
              child: Center(child: _buildInner(Colors.white)),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInner(Color fg) {
    if (loading) {
      return SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(
          strokeWidth: 2.2,
          valueColor: AlwaysStoppedAnimation<Color>(fg),
        ),
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[
          Icon(icon, size: compact ? 17 : 19, color: fg),
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: fg,
              fontWeight: FontWeight.w700,
              fontSize: compact ? 13 : 14,
              letterSpacing: 0.4,
            ),
          ),
        ),
      ],
    );
  }
}
