import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// A.R.C. Design System Colors
/// Modern Dark Theme - Readable & Professional
class ARCColors {
  // Background Colors - Softer dark tones
  static const Color background = Color(0xFF0D1117);      // GitHub dark
  static const Color surface = Color(0xFF161B22);         // Elevated surface
  static const Color surfaceLight = Color(0xFF21262D);    // Cards, inputs
  static const Color surfaceBorder = Color(0xFF30363D);   // Subtle borders
  
  // Primary Colors - Softer, easier on eyes
  static const Color primary = Color(0xFF58A6FF);         // Soft blue (links, primary actions)
  static const Color primaryMuted = Color(0xFF388BFD);    // Darker blue
  static const Color accent = Color(0xFF7EE787);          // Soft green (success, positive)
  static const Color accentMuted = Color(0xFF56D364);     // Darker green
  
  // Text Colors - High contrast, readable
  static const Color textPrimary = Color(0xFFF0F6FC);     // Main text
  static const Color textSecondary = Color(0xFF8B949E);   // Secondary text
  static const Color textMuted = Color(0xFF6E7681);       // Muted/disabled
  static const Color textLink = Color(0xFF58A6FF);        // Links
  
  // Status Colors
  static const Color success = Color(0xFF7EE787);         // Green
  static const Color warning = Color(0xFFF0883E);         // Orange
  static const Color error = Color(0xFFF85149);           // Red
  static const Color info = Color(0xFF58A6FF);            // Blue
  
  // Energy-specific colors
  static const Color solar = Color(0xFFFFD93D);           // Solar yellow
  static const Color battery = Color(0xFF7EE787);         // Battery green
  static const Color grid = Color(0xFF58A6FF);            // Grid blue
  static const Color consumption = Color(0xFFF0883E);     // Usage orange
  static const Color export = Color(0xFF7EE787);          // Export green
  static const Color import_ = Color(0xFFF85149);         // Import red
  
  // Chart Colors
  static const List<Color> chartPalette = [
    Color(0xFF58A6FF),
    Color(0xFF7EE787),
    Color(0xFFF0883E),
    Color(0xFFBC8CFF),
    Color(0xFFFFD93D),
    Color(0xFFF85149),
  ];
}

/// A.R.C. Theme Configuration
class ARCTheme {
  // Color aliases for convenience
  static const Color pureBlack = ARCColors.background;
  static const Color voltGreen = ARCColors.accent;
  static const Color cyberMagenta = ARCColors.primary;
  static const Color arcticWhite = ARCColors.textPrimary;
  static const Color gridBlue = ARCColors.grid;
  static const Color warningOrange = ARCColors.warning;
  static const Color criticalRed = ARCColors.error;
  static const Color darkGray = ARCColors.surface;
  static const Color mediumGray = ARCColors.surfaceLight;
  static const Color lightGray = ARCColors.surfaceBorder;
  static const Color textGray = ARCColors.textSecondary;
  static const Color offWhite = ARCColors.textPrimary;

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: ARCColors.background,
      
      // Color Scheme
      colorScheme: const ColorScheme.dark(
        primary: ARCColors.primary,
        secondary: ARCColors.accent,
        surface: ARCColors.surface,
        background: ARCColors.background,
        error: ARCColors.error,
        onPrimary: ARCColors.background,
        onSecondary: ARCColors.background,
        onSurface: ARCColors.textPrimary,
        onBackground: ARCColors.textPrimary,
        onError: ARCColors.textPrimary,
        outline: ARCColors.surfaceBorder,
      ),
      
      // Typography
      textTheme: _buildTextTheme(),
      
      // AppBar
      appBarTheme: AppBarTheme(
        backgroundColor: ARCColors.background,
        foregroundColor: ARCColors.textPrimary,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.inter(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: ARCColors.textPrimary,
          letterSpacing: -0.5,
        ),
      ),
      
      // Cards
      cardTheme: CardThemeData(
        color: ARCColors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(
            color: ARCColors.surfaceBorder,
            width: 1,
          ),
        ),
        margin: const EdgeInsets.all(8),
      ),
      
      // Elevated Buttons
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: ARCColors.primary,
          foregroundColor: ARCColors.background,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          textStyle: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            letterSpacing: 0,
          ),
        ),
      ),
      
      // Outlined Buttons
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ARCColors.textPrimary,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          side: const BorderSide(color: ARCColors.surfaceBorder, width: 1),
          textStyle: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            letterSpacing: 0,
          ),
        ),
      ),
      
      // Text Buttons
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: ARCColors.primary,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          textStyle: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            letterSpacing: 0,
          ),
        ),
      ),
      
      // Input Decoration
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: ARCColors.surfaceLight,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: ARCColors.surfaceBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: ARCColors.surfaceBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: ARCColors.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: ARCColors.error),
        ),
        hintStyle: GoogleFonts.inter(
          color: ARCColors.textMuted,
          fontSize: 14,
        ),
        labelStyle: GoogleFonts.inter(
          color: ARCColors.textSecondary,
          fontSize: 14,
        ),
      ),
      
      // Icon Theme
      iconTheme: const IconThemeData(
        color: ARCColors.textSecondary,
        size: 24,
      ),
      
      // Floating Action Button
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: ARCColors.primary,
        foregroundColor: ARCColors.background,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      
      // Switch
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return ARCColors.textPrimary;
          }
          return ARCColors.textMuted;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return ARCColors.accent;
          }
          return ARCColors.surfaceBorder;
        }),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      
      // Slider
      sliderTheme: SliderThemeData(
        activeTrackColor: ARCColors.primary,
        inactiveTrackColor: ARCColors.surfaceBorder,
        thumbColor: ARCColors.primary,
        overlayColor: ARCColors.primary.withOpacity(0.2),
        valueIndicatorColor: ARCColors.primary,
        valueIndicatorTextStyle: GoogleFonts.inter(
          color: ARCColors.background,
          fontWeight: FontWeight.w600,
        ),
      ),
      
      // Bottom Navigation Bar
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: ARCColors.surface,
        selectedItemColor: ARCColors.primary,
        unselectedItemColor: ARCColors.textMuted,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
        selectedLabelStyle: GoogleFonts.inter(
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelStyle: GoogleFonts.inter(
          fontSize: 11,
        ),
      ),
      
      // Dialog
      dialogTheme: DialogThemeData(
        backgroundColor: ARCColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: ARCColors.surfaceBorder),
        ),
        titleTextStyle: GoogleFonts.inter(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: ARCColors.textPrimary,
        ),
      ),
      
      // Divider
      dividerTheme: const DividerThemeData(
        color: ARCColors.surfaceBorder,
        thickness: 1,
        space: 1,
      ),
      
      // Tooltip
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: ARCColors.surfaceLight,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: ARCColors.surfaceBorder),
        ),
        textStyle: GoogleFonts.inter(
          color: ARCColors.textPrimary,
          fontSize: 12,
        ),
      ),
      
      // Snackbar
      snackBarTheme: SnackBarThemeData(
        backgroundColor: ARCColors.surfaceLight,
        contentTextStyle: GoogleFonts.inter(
          color: ARCColors.textPrimary,
          fontSize: 14,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        behavior: SnackBarBehavior.floating,
      ),
      
      // List Tile
      listTileTheme: ListTileThemeData(
        tileColor: Colors.transparent,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        titleTextStyle: GoogleFonts.inter(
          fontSize: 15,
          fontWeight: FontWeight.w500,
          color: ARCColors.textPrimary,
        ),
        subtitleTextStyle: GoogleFonts.inter(
          fontSize: 13,
          color: ARCColors.textSecondary,
        ),
      ),
      
      // Progress Indicator
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: ARCColors.primary,
        linearTrackColor: ARCColors.surfaceBorder,
      ),
    );
  }
  
  static TextTheme _buildTextTheme() {
    return TextTheme(
      // Display styles
      displayLarge: GoogleFonts.inter(
        fontSize: 48,
        fontWeight: FontWeight.w700,
        color: ARCColors.textPrimary,
        letterSpacing: -1.5,
      ),
      displayMedium: GoogleFonts.inter(
        fontSize: 36,
        fontWeight: FontWeight.w700,
        color: ARCColors.textPrimary,
        letterSpacing: -1,
      ),
      displaySmall: GoogleFonts.inter(
        fontSize: 28,
        fontWeight: FontWeight.w600,
        color: ARCColors.textPrimary,
        letterSpacing: -0.5,
      ),
      
      // Headline styles
      headlineLarge: GoogleFonts.inter(
        fontSize: 24,
        fontWeight: FontWeight.w600,
        color: ARCColors.textPrimary,
        letterSpacing: -0.5,
      ),
      headlineMedium: GoogleFonts.inter(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: ARCColors.textPrimary,
        letterSpacing: -0.25,
      ),
      headlineSmall: GoogleFonts.inter(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: ARCColors.textPrimary,
      ),
      
      // Title styles
      titleLarge: GoogleFonts.inter(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: ARCColors.textPrimary,
      ),
      titleMedium: GoogleFonts.inter(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: ARCColors.textPrimary,
      ),
      titleSmall: GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: ARCColors.textPrimary,
      ),
      
      // Body styles
      bodyLarge: GoogleFonts.inter(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        color: ARCColors.textPrimary,
        height: 1.5,
      ),
      bodyMedium: GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: ARCColors.textPrimary,
        height: 1.5,
      ),
      bodySmall: GoogleFonts.inter(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: ARCColors.textSecondary,
        height: 1.4,
      ),
      
      // Label styles
      labelLarge: GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: ARCColors.textPrimary,
        letterSpacing: 0.1,
      ),
      labelMedium: GoogleFonts.inter(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: ARCColors.textSecondary,
        letterSpacing: 0.1,
      ),
      labelSmall: GoogleFonts.inter(
        fontSize: 11,
        fontWeight: FontWeight.w500,
        color: ARCColors.textMuted,
        letterSpacing: 0.1,
      ),
    );
  }
}
