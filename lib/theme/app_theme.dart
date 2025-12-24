import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Ultra-Premium Palette ("Aurora")
  
  // Light Mode
  static const Color lightPrimary = Color(0xFF6200EA); // Deep Purple Accent
  static const Color lightSecondary = Color(0xFF00BFA5); // Teal Accent
  static const Color lightBackground = Color(0xFFF3F4F6); // Soft Cloud
  static const Color lightSurface = Colors.white; 

  // Dark Mode
  static const Color darkPrimary = Color(0xFFB388FF); // Soft Purple
  static const Color darkSecondary = Color(0xFF64FFDA); // Soft Teal
  static const Color darkBackground = Color(0xFF0F172A); // Deep Navy/Slate
  static const Color darkSurface = Color(0xFF1E293B); // Slate

  // Typography
  static TextTheme _buildTextTheme(TextTheme base, bool isDark) {
    // Headers: Outfit (Geometric, Modern)
    // Body: Lora (Serif, Elegant, Readable)
    final Color textColor = isDark ? Colors.white : const Color(0xFF1E293B);
    
    return base.copyWith(
      displayLarge: GoogleFonts.outfit(
          fontWeight: FontWeight.bold, fontSize: 32, letterSpacing: -1.0, color: textColor),
      displayMedium: GoogleFonts.outfit(
          fontWeight: FontWeight.bold, fontSize: 28, letterSpacing: -0.5, color: textColor),
      displaySmall: GoogleFonts.outfit(
          fontWeight: FontWeight.w600, fontSize: 24, color: textColor),
      headlineMedium: GoogleFonts.outfit(
          fontWeight: FontWeight.w600, fontSize: 20, color: textColor),
      headlineSmall: GoogleFonts.lora( // Artistic touch for section headers
          fontWeight: FontWeight.bold, fontSize: 22, color: textColor, fontStyle: FontStyle.italic),
      titleLarge: GoogleFonts.outfit(
          fontWeight: FontWeight.w600, fontSize: 18, color: textColor),
      titleMedium: GoogleFonts.outfit(
          fontWeight: FontWeight.w500, fontSize: 16, color: textColor),
      bodyLarge: GoogleFonts.lora(fontSize: 18, height: 1.6, color: textColor.withOpacity(0.9)), // Serif for reading
      bodyMedium: GoogleFonts.lora(fontSize: 16, height: 1.5, color: textColor.withOpacity(0.9)),
      bodySmall: GoogleFonts.outfit(fontSize: 12, color: textColor.withOpacity(0.7)),
      labelLarge: GoogleFonts.outfit(
          fontWeight: FontWeight.w600, fontSize: 14, color: textColor),
    );
  }

  static ThemeData lightTheme = ThemeData(
    brightness: Brightness.light,
    primaryColor: lightPrimary,
    scaffoldBackgroundColor: lightBackground,
    useMaterial3: true,
    colorScheme: ColorScheme.light(
      primary: lightPrimary,
      secondary: lightSecondary,
      surface: lightSurface,
      surfaceContainerHighest: Colors.grey.shade100,
      onPrimary: Colors.white,
      onSecondary: Colors.black,
      onSurface: const Color(0xFF1E293B),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent, // Glass effect will be handled by UI
      elevation: 0,
      iconTheme: IconThemeData(color: Color(0xFF1E293B)),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: Colors.white.withOpacity(0.7),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white.withOpacity(0.6),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: lightPrimary, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: lightPrimary,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        elevation: 10,
        shadowColor: lightPrimary.withOpacity(0.5),
        textStyle: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16),
      ),
    ),
    textTheme: _buildTextTheme(ThemeData.light().textTheme, false),
  );

  static ThemeData darkTheme = ThemeData(
    brightness: Brightness.dark,
    primaryColor: darkPrimary,
    scaffoldBackgroundColor: darkBackground,
    useMaterial3: true,
    colorScheme: ColorScheme.dark(
      primary: darkPrimary,
      secondary: darkSecondary,
      surface: darkSurface,
      surfaceContainerHighest: const Color(0xFF2C2C2C),
      onPrimary: Colors.black,
      onSecondary: Colors.black,
      onSurface: Colors.white,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      iconTheme: IconThemeData(color: Colors.white),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: const Color(0xFF1E293B).withOpacity(0.6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFF1E293B).withOpacity(0.6),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: darkPrimary, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: darkPrimary,
        foregroundColor: Colors.black,
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        elevation: 10,
        shadowColor: darkPrimary.withOpacity(0.5),
        textStyle: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16),
      ),
    ),
    textTheme: _buildTextTheme(ThemeData.dark().textTheme, true),
  );
}
