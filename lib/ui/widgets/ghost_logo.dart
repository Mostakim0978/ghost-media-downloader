import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/ghost_colors.dart';

/// Thermal-friendly neon GHOST wordmark & emblem (zero 60/120fps idle repaints).
class GhostLogo extends StatelessWidget {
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
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: iconSize,
            height: iconSize,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(iconSize * 0.28),
              boxShadow: [
                BoxShadow(
                  color: GhostColors.neonPurple.withValues(alpha: 0.35),
                  blurRadius: 10,
                ),
              ],
              border: Border.all(
                color: GhostColors.neonCyan.withValues(alpha: 0.55),
                width: 1.2,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(iconSize * 0.25),
              child: Image.asset(
                AppConstants.appIconAsset,
                fit: BoxFit.cover,
              ),
            ),
          ),
          if (fontSize > 0) ...[
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                ShaderMask(
                  shaderCallback: (bounds) =>
                      GhostColors.rgbAccentGradient.createShader(bounds),
                  child: Text(
                    AppConstants.appName,
                    style: GoogleFonts.orbitron(
                      fontSize: fontSize,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 3.0,
                      color: Colors.white,
                    ),
                  ),
                ),
                if (showTagline)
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
        ],
      ),
    );
  }
}
