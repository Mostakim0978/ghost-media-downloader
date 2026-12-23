import 'package:material_ui/material_ui.dart';

class GhostColors {
  // Deep Obsidian & Dark Violet Surfaces
  static const Color voidBlack = Color(0xFF06040D);
  static const Color deepObsidian = Color(0xFF0C0818);
  static const Color twilightSurface = Color(0xFF150F29);
  static const Color elevatedCard = Color(0xFF1C1436);
  static const Color glassBorder = Color(0x38A855F7);

  // Neon Cyberpunk Accents
  static const Color neonPurple = Color(0xFFA855F7);
  static const Color electricViolet = Color(0xFF7C3AED);
  static const Color neonCyan = Color(0xFF22D3EE);
  static const Color deepCyan = Color(0xFF06B6D4);
  static const Color cyberMagenta = Color(0xFFEC4899);

  // Semantic Status Colors
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFF43F5E);
  static const Color info = Color(0xFF38BDF8);

  // Typography Hierarchy
  static const Color textPrimary = Color(0xFFF8FAFC);
  static const Color textSecondary = Color(0xFFB4A9D6);
  static const Color textMuted = Color(0xFF766B99);

  // Signature Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [electricViolet, neonPurple, neonCyan],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient rgbAccentGradient = LinearGradient(
    colors: [cyberMagenta, neonPurple, neonCyan],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  static const LinearGradient cardSurfaceGradient = LinearGradient(
    colors: [Color(0xCC191130), Color(0xB30E0A1D)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient backgroundGradient = LinearGradient(
    colors: [Color(0xFF05030A), Color(0xFF0B0718), Color(0xFF110A24)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static List<BoxShadow> neonGlow({
    Color color = neonPurple,
    double blur = 20,
    double opacity = 0.35,
  }) {
    return [
      BoxShadow(
        color: color.withValues(alpha: opacity),
        blurRadius: blur,
        spreadRadius: 0,
      ),
    ];
  }
}
