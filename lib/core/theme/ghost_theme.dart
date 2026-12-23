import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'ghost_colors.dart';

class GhostTheme {
  static ThemeData buildTheme({Color? customAccent}) {
    final primary = customAccent ?? GhostColors.neonPurple;
    final baseTextTheme = GoogleFonts.plusJakartaSansTextTheme(
      ThemeData.dark().textTheme,
    );

    final displayStyle = GoogleFonts.orbitron(
      color: GhostColors.textPrimary,
      fontWeight: FontWeight.w700,
      letterSpacing: 1.2,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: GhostColors.voidBlack,
      colorScheme: ColorScheme.dark(
        primary: primary,
        secondary: GhostColors.neonCyan,
        tertiary: GhostColors.cyberMagenta,
        surface: GhostColors.deepObsidian,
        error: GhostColors.error,
        onPrimary: Colors.white,
        onSecondary: GhostColors.voidBlack,
        onSurface: GhostColors.textPrimary,
      ),
      textTheme: baseTextTheme.copyWith(
        displayLarge: displayStyle.copyWith(fontSize: 32),
        displayMedium: displayStyle.copyWith(fontSize: 26),
        headlineMedium: displayStyle.copyWith(fontSize: 20),
        headlineSmall: GoogleFonts.spaceGrotesk(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: GhostColors.textPrimary,
        ),
        titleLarge: GoogleFonts.spaceGrotesk(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: GhostColors.textPrimary,
        ),
        titleMedium: GoogleFonts.plusJakartaSans(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: GhostColors.textPrimary,
        ),
        bodyLarge: GoogleFonts.plusJakartaSans(
          fontSize: 14,
          color: GhostColors.textPrimary,
        ),
        bodyMedium: GoogleFonts.plusJakartaSans(
          fontSize: 13,
          color: GhostColors.textSecondary,
        ),
        bodySmall: GoogleFonts.plusJakartaSans(
          fontSize: 11.5,
          color: GhostColors.textMuted,
        ),
        labelLarge: GoogleFonts.spaceGrotesk(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
          color: GhostColors.textPrimary,
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0x99120D24),
        hintStyle: const TextStyle(color: GhostColors.textMuted, fontSize: 13.5),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: primary.withValues(alpha: 0.25)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: primary.withValues(alpha: 0.25)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: GhostColors.neonCyan, width: 1.5),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: GhostColors.neonPurple.withValues(alpha: 0.14),
        thickness: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: GhostColors.elevatedCard,
        contentTextStyle: const TextStyle(
          color: GhostColors.textPrimary,
          fontSize: 13,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: GhostColors.neonCyan.withValues(alpha: 0.35)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: GhostColors.deepObsidian,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: GhostColors.neonPurple.withValues(alpha: 0.35)),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: GhostColors.deepObsidian,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          side: BorderSide(color: GhostColors.neonPurple.withValues(alpha: 0.3)),
        ),
      ),
    );
  }
}
