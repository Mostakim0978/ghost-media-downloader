import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/ghost_colors.dart';

class GhostLogo extends StatefulWidget {
  final double iconSize;
  final double fontSize;
  final bool showTagline;

  const GhostLogo({
    super.key,
    this.iconSize = 36,
    this.fontSize = 20,
    this.showTagline = false,
  });

  @override
  State<GhostLogo> createState() => _GhostLogoState();
}

class _GhostLogoState extends State<GhostLogo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shimmerController;

  @override
  void initState() {
    super.initState();
    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
  }

  @override
  void dispose() {
    _shimmerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedBuilder(
          animation: _shimmerController,
          builder: (context, child) {
            final pulse = 0.55 +
                0.45 *
                    (1 - ((_shimmerController.value - 0.5).abs() * 2));
            return Container(
              width: widget.iconSize,
              height: widget.iconSize,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(widget.iconSize * 0.28),
                boxShadow: [
                  BoxShadow(
                    color: GhostColors.neonPurple.withValues(alpha: 0.45 * pulse),
                    blurRadius: 14,
                  ),
                  BoxShadow(
                    color: GhostColors.neonCyan.withValues(alpha: 0.30 * pulse),
                    blurRadius: 16,
                    offset: const Offset(2, 2),
                  ),
                ],
                border: Border.all(
                  color: GhostColors.neonCyan.withValues(alpha: 0.55),
                  width: 1.2,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(widget.iconSize * 0.25),
                child: Image.asset(
                  AppConstants.appIconAsset,
                  fit: BoxFit.cover,
                ),
              ),
            );
          },
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedBuilder(
              animation: _shimmerController,
              builder: (context, _) {
                final slide = -1.0 + (_shimmerController.value * 3.0);
                return ShaderMask(
                  shaderCallback: (bounds) => LinearGradient(
                    colors: const [
                      GhostColors.neonPurple,
                      GhostColors.neonCyan,
                      Colors.white,
                      GhostColors.cyberMagenta,
                      GhostColors.neonPurple,
                    ],
                    begin: Alignment(slide - 1.0, 0),
                    end: Alignment(slide + 1.0, 0),
                  ).createShader(bounds),
                  child: Text(
                    AppConstants.appName,
                    style: GoogleFonts.orbitron(
                      fontSize: widget.fontSize,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 3.0,
                      color: Colors.white,
                    ),
                  ),
                );
              },
            ),
            if (widget.showTagline)
              Text(
                AppConstants.tagline.toUpperCase(),
                style: GoogleFonts.spaceGrotesk(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.8,
                  color: GhostColors.neonCyan.withValues(alpha: 0.85),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
