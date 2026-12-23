import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/ghost_colors.dart';
import '../widgets/cyber_background.dart';
import '../widgets/cyber_loader.dart';

class SplashScreen extends StatefulWidget {
  final VoidCallback onFinished;

  const SplashScreen({super.key, required this.onFinished});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1650),
    )..forward();

    Future<void>.delayed(const Duration(milliseconds: 1900), () {
      if (mounted) widget.onFinished();
    });
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CyberBackground(
        child: Center(
          child: FadeTransition(
            opacity: CurvedAnimation(parent: _anim, curve: Curves.easeOut),
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 128,
                    height: 128,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(32),
                      border: Border.all(
                        color: GhostColors.neonCyan.withValues(alpha: 0.7),
                        width: 1.8,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: GhostColors.neonPurple.withValues(alpha: 0.45),
                          blurRadius: 34,
                        ),
                        BoxShadow(
                          color: GhostColors.neonCyan.withValues(alpha: 0.35),
                          blurRadius: 28,
                          offset: const Offset(4, 4),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(30),
                      child: Image.asset(
                        AppConstants.appIconAsset,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  ShaderMask(
                    shaderCallback: (bounds) =>
                        GhostColors.rgbAccentGradient.createShader(bounds),
                    child: Text(
                      AppConstants.appName,
                      style: GoogleFonts.orbitron(
                        fontSize: 38,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 7,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    AppConstants.tagline.toUpperCase(),
                    style: GoogleFonts.spaceGrotesk(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 2.6,
                      color: GhostColors.neonCyan,
                    ),
                  ),
                  const SizedBox(height: 36),
                  const CyberLoader(size: 40, label: 'Booting GHOST Media Core...'),
                  const SizedBox(height: 44),
                  Text(
                    'Crafted by ${AppConstants.developer}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: GhostColors.textMuted,
                      letterSpacing: 0.8,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
