import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// A.R.C. Design System v4.0
/// NEOBRUTALIST Energy Management
/// Bold borders, stark contrasts, compact layouts, red/blue palette

class ARCColors {
  // Core Palette - Pure blacks
  static const Color background = Color(0xFF0A0A0A);        // Pure black
  static const Color surface = Color(0xFF111111);            // Card surface
  static const Color surfaceElevated = Color(0xFF1A1A1A);    // Elevated
  static const Color surfaceBorder = Color(0xFF333333);      // Borders
  
  // Primary - Electric Red
  static const Color primary = Color(0xFFFF3B3B);            // Neon red
  static const Color primaryLight = Color(0xFFFF6B6B);       // Light red
  static const Color primaryDim = Color(0xFFCC2F2F);         // Dark red
  static const Color primarySubtle = Color(0xFF2A1515);      // Red tint bg
  
  // Secondary - Electric Blue
  static const Color secondary = Color(0xFF3B82F6);          // Electric blue
  static const Color secondaryLight = Color(0xFF60A5FA);     // Light blue
  static const Color tertiary = Color(0xFF8B5CF6);           // Purple accent
  
  // Functional Colors - Saturated
  static const Color success = Color(0xFF22C55E);            // Bright green
  static const Color warning = Color(0xFFFBBF24);            // Yellow
  static const Color error = Color(0xFFFF3B3B);              // Red
  static const Color info = Color(0xFF3B82F6);               // Blue
  
  // Text - High contrast
  static const Color textPrimary = Color(0xFFFFFFFF);        // Pure white
  static const Color textSecondary = Color(0xFFB0B0B0);      // Gray
  static const Color textMuted = Color(0xFF707070);          // Muted
  static const Color textAccent = primary;
  
  // Energy Specific - Bold palette
  static const Color solar = Color(0xFFFBBF24);              // Yellow
  static const Color battery = Color(0xFF22C55E);            // Green
  static const Color grid = Color(0xFF3B82F6);               // Blue
  static const Color consumption = Color(0xFFFF3B3B);        // Red
  static const Color export = Color(0xFF22C55E);             // Green
  static const Color import_ = Color(0xFFFF3B3B);            // Red
  
  // Neural/AI Visualization
  static const Color neuralActive = Color(0xFF3B82F6);
  static const Color neuralInactive = Color(0xFF333333);
  static const Color neuralPulse = Color(0xFF60A5FA);
  
  // Legacy Aliases
  static const Color darkGray = surface;
  static const Color offWhite = textPrimary;
  static const Color textGray = textSecondary;
  static const Color mediumGray = textMuted;
  static const Color cyberMagenta = tertiary;
  static const Color voltGreen = success;
  static const Color pureBlack = background;
  static const Color lightGray = Color(0xFF555555);
  static const Color criticalRed = error;
  static const Color warningOrange = warning;
  static const Color gridBlue = grid;
  static const Color accent = primary;
  static const Color voidBlack = background;
  static const Color arcticWhite = textPrimary;
  
  // Chart Palette
  static const List<Color> chartPalette = [
    Color(0xFFFF3B3B),  // Red
    Color(0xFF3B82F6),  // Blue
    Color(0xFF22C55E),  // Green
    Color(0xFFFBBF24),  // Yellow
    Color(0xFF8B5CF6),  // Purple
    Color(0xFFEC4899),  // Pink
  ];
  
  // Gradients - None for brutalism, solid colors
  static const LinearGradient cardGradient = LinearGradient(
    colors: [Color(0xFF1A1A1A), Color(0xFF111111)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
  
  static LinearGradient subtleGlow(Color color) => LinearGradient(
    colors: [color.withOpacity(0.2), color.withOpacity(0.05)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
}

/// Spacing system - COMPACT
class ARCSpacing {
  static const double xs = 2;
  static const double sm = 4;
  static const double md = 8;
  static const double lg = 12;
  static const double xl = 16;
  static const double xxl = 24;
  static const double section = 32;
}

/// Border system - BRUTAL thick borders, no radius
class ARCBorders {
  static const double thin = 1;
  static const double medium = 2;
  static const double thick = 3;
  static const double brutal = 4;
  
  // NO RADIUS - Sharp corners for brutalism
  static const BorderRadius radiusSm = BorderRadius.zero;
  static const BorderRadius radiusMd = BorderRadius.zero;
  static const BorderRadius radiusLg = BorderRadius.zero;
  static const BorderRadius radiusXl = BorderRadius.zero;
  
  static Border thinBorder([Color? color]) => Border.all(
    color: color ?? ARCColors.surfaceBorder,
    width: thin,
  );
  
  static Border accentBorder([Color? color]) => Border.all(
    color: color ?? ARCColors.primary,
    width: medium,
  );
  
  static Border brutalBorder([Color? color]) => Border.all(
    color: color ?? ARCColors.primary,
    width: brutal,
  );
  
  static Border leftAccent([Color? color]) => Border(
    left: BorderSide(color: color ?? ARCColors.primary, width: brutal),
    top: BorderSide(color: ARCColors.surfaceBorder, width: thin),
    right: BorderSide(color: ARCColors.surfaceBorder, width: thin),
    bottom: BorderSide(color: ARCColors.surfaceBorder, width: thin),
  );
  
  static Border bottomAccent([Color? color]) => Border(
    left: BorderSide(color: ARCColors.surfaceBorder, width: thin),
    top: BorderSide(color: ARCColors.surfaceBorder, width: thin),
    right: BorderSide(color: ARCColors.surfaceBorder, width: thin),
    bottom: BorderSide(color: color ?? ARCColors.primary, width: brutal),
  );
}

/// Shadows - BRUTAL hard shadows
class ARCShadows {
  static List<BoxShadow> subtle = [
    const BoxShadow(
      color: Colors.black,
      blurRadius: 0,
      offset: Offset(2, 2),
    ),
  ];
  
  static List<BoxShadow> brutal([Color? color]) => [
    BoxShadow(
      color: color ?? Colors.black,
      blurRadius: 0,
      offset: const Offset(4, 4),
    ),
  ];
  
  static List<BoxShadow> glow([Color? color]) => [
    BoxShadow(
      color: (color ?? ARCColors.primary).withOpacity(0.4),
      blurRadius: 0,
      spreadRadius: 2,
    ),
  ];
}

/// Typography System - Bold mono + sans
class ARCTypography {
  // Primary font - Bold sans
  static TextStyle sans({
    double size = 13,
    FontWeight weight = FontWeight.w500,
    Color? color,
    double letterSpacing = 0.5,
    double? height,
  }) => GoogleFonts.spaceGrotesk(
    fontSize: size,
    fontWeight: weight,
    color: color ?? ARCColors.textPrimary,
    letterSpacing: letterSpacing,
    height: height,
  );
  
  // Serif = Sans for brutalism (no serif)
  static TextStyle serif({
    double size = 13,
    FontWeight weight = FontWeight.w700,
    Color? color,
    double letterSpacing = 1,
    double? height,
  }) => GoogleFonts.spaceGrotesk(
    fontSize: size,
    fontWeight: weight,
    color: color ?? ARCColors.textPrimary,
    letterSpacing: letterSpacing,
    height: height,
  );
  
  // Monospace for data
  static TextStyle mono({
    double size = 13,
    FontWeight weight = FontWeight.w600,
    Color? color,
    double letterSpacing = 0,
  }) => GoogleFonts.jetBrainsMono(
    fontSize: size,
    fontWeight: weight,
    color: color ?? ARCColors.textPrimary,
    letterSpacing: letterSpacing,
  );
  
  // Display - BOLD CAPS
  static TextStyle display = GoogleFonts.spaceGrotesk(
    fontSize: 24,
    fontWeight: FontWeight.w800,
    color: ARCColors.textPrimary,
    letterSpacing: 2,
    height: 1.1,
  );
  
  // Title
  static TextStyle title = GoogleFonts.spaceGrotesk(
    fontSize: 18,
    fontWeight: FontWeight.w700,
    color: ARCColors.textPrimary,
    letterSpacing: 1,
    height: 1.2,
  );
  
  // Subtitle
  static TextStyle subtitle = GoogleFonts.spaceGrotesk(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: ARCColors.textPrimary,
    letterSpacing: 0.5,
    height: 1.3,
  );
  
  // Body
  static TextStyle body = GoogleFonts.spaceGrotesk(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    color: ARCColors.textSecondary,
    letterSpacing: 0.3,
    height: 1.4,
  );
  
  // Body Small
  static TextStyle bodySmall = GoogleFonts.spaceGrotesk(
    fontSize: 11,
    fontWeight: FontWeight.w400,
    color: ARCColors.textSecondary,
    letterSpacing: 0.2,
    height: 1.3,
  );
  
  // Caption
  static TextStyle caption = GoogleFonts.spaceGrotesk(
    fontSize: 10,
    fontWeight: FontWeight.w500,
    color: ARCColors.textMuted,
    letterSpacing: 0.5,
    height: 1.2,
  );
  
  // Label - UPPERCASE
  static TextStyle label = GoogleFonts.spaceGrotesk(
    fontSize: 9,
    fontWeight: FontWeight.w700,
    color: ARCColors.textSecondary,
    letterSpacing: 2,
  );
  
  // Data display
  static TextStyle data = GoogleFonts.jetBrainsMono(
    fontSize: 28,
    fontWeight: FontWeight.w700,
    color: ARCColors.textPrimary,
    letterSpacing: -1,
    height: 1,
  );
  
  // Small data
  static TextStyle dataSmall = GoogleFonts.jetBrainsMono(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: ARCColors.textPrimary,
    letterSpacing: -0.5,
  );
}

/// Main Theme
class ARCTheme {
  // Legacy aliases
  static const Color pureBlack = ARCColors.background;
  static const Color voltGreen = ARCColors.primary;
  static const Color cyberMagenta = ARCColors.secondary;
  static const Color arcticWhite = ARCColors.textPrimary;
  static const Color gridBlue = ARCColors.grid;
  static const Color warningOrange = ARCColors.warning;
  static const Color criticalRed = ARCColors.error;
  static const Color darkGray = ARCColors.surface;
  static const Color mediumGray = ARCColors.surfaceElevated;
  static const Color lightGray = ARCColors.surfaceBorder;
  static const Color textGray = ARCColors.textSecondary;
  static const Color offWhite = ARCColors.textPrimary;
  
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: ARCColors.background,
      
      colorScheme: const ColorScheme.dark(
        primary: ARCColors.primary,
        secondary: ARCColors.secondary,
        tertiary: ARCColors.tertiary,
        surface: ARCColors.surface,
        background: ARCColors.background,
        error: ARCColors.error,
        onPrimary: ARCColors.background,
        onSecondary: ARCColors.textPrimary,
        onSurface: ARCColors.textPrimary,
        onBackground: ARCColors.textPrimary,
        onError: ARCColors.textPrimary,
        outline: ARCColors.surfaceBorder,
      ),
      
      textTheme: TextTheme(
        displayLarge: ARCTypography.display,
        headlineMedium: ARCTypography.title,
        titleMedium: ARCTypography.subtitle,
        bodyMedium: ARCTypography.body,
        bodySmall: ARCTypography.caption,
        labelSmall: ARCTypography.label,
      ),
      
      cardTheme: const CardThemeData(
        elevation: 0,
        color: Colors.transparent,
      ),
      
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: ARCColors.textPrimary,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: ARCTypography.title,
      ),
      
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: ARCColors.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: ARCBorders.radiusMd,
          borderSide: BorderSide(color: ARCColors.surfaceBorder, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: ARCBorders.radiusMd,
          borderSide: BorderSide(color: ARCColors.surfaceBorder.withOpacity(0.5), width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: ARCBorders.radiusMd,
          borderSide: BorderSide(color: ARCColors.primary.withOpacity(0.7), width: 1.5),
        ),
        hintStyle: ARCTypography.body.copyWith(color: ARCColors.textMuted),
      ),
      
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: ARCColors.primary,
          foregroundColor: ARCColors.background,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: ARCBorders.radiusMd,
          ),
          textStyle: ARCTypography.sans(
            size: 15,
            weight: FontWeight.w600,
            letterSpacing: 0.3,
          ),
        ),
      ),
      
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ARCColors.primary,
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: ARCBorders.radiusMd,
          ),
          side: BorderSide(color: ARCColors.primary.withOpacity(0.5), width: 1.5),
          textStyle: ARCTypography.sans(
            size: 15,
            weight: FontWeight.w600,
            letterSpacing: 0.3,
          ),
        ),
      ),
      
      iconTheme: const IconThemeData(
        color: ARCColors.textSecondary,
        size: 22,
      ),
      
      dividerTheme: DividerThemeData(
        color: ARCColors.surfaceBorder.withOpacity(0.5),
        thickness: 1,
        space: 1,
      ),
      
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: ARCColors.surface,
        selectedItemColor: ARCColors.primary,
        unselectedItemColor: ARCColors.textMuted,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
    );
  }
}

// ============================================================================
// CUSTOM WIDGETS - Premium Design Components
// ============================================================================

/// Premium Card - Elegant container with gradient
class BrutalCard extends StatelessWidget {
  final Widget child;
  final Color? accentColor;
  final EdgeInsets? padding;
  final EdgeInsets? margin;
  final VoidCallback? onTap;
  final bool showLeftAccent;
  final bool showGlow;
  
  const BrutalCard({
    super.key,
    required this.child,
    this.accentColor,
    this.padding,
    this.margin,
    this.onTap,
    this.showLeftAccent = true,
    this.showGlow = false,
  });
  
  @override
  Widget build(BuildContext context) {
    final color = accentColor ?? ARCColors.primary;
    
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: margin ?? const EdgeInsets.only(bottom: ARCSpacing.md),
        decoration: BoxDecoration(
          gradient: ARCColors.cardGradient,
          borderRadius: ARCBorders.radiusLg,
          border: Border.all(
            color: showLeftAccent 
                ? color.withOpacity(0.3)
                : ARCColors.surfaceBorder.withOpacity(0.4),
            width: 0.5,
          ),
          boxShadow: showGlow ? ARCShadows.glow(color) : ARCShadows.subtle,
        ),
        child: ClipRRect(
          borderRadius: ARCBorders.radiusLg,
          child: Stack(
            children: [
              if (showGlow)
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: ARCColors.subtleGlow(color),
                    ),
                  ),
                ),
              if (showLeftAccent)
                Positioned(
                  left: 0,
                  top: 16,
                  bottom: 16,
                  child: Container(
                    width: 3,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: const BorderRadius.horizontal(right: Radius.circular(2)),
                    ),
                  ),
                ),
              Padding(
                padding: padding ?? const EdgeInsets.all(ARCSpacing.lg),
                child: child,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Data Card - For displaying metrics
class DataCard extends StatelessWidget {
  final String label;
  final String value;
  final String? unit;
  final Color? accentColor;
  final IconData? icon;
  final Widget? trend;
  
  const DataCard({
    super.key,
    required this.label,
    required this.value,
    this.unit,
    this.accentColor,
    this.icon,
    this.trend,
  });
  
  @override
  Widget build(BuildContext context) {
    final color = accentColor ?? ARCColors.primary;
    
    return Container(
      padding: const EdgeInsets.all(ARCSpacing.lg),
      decoration: BoxDecoration(
        gradient: ARCColors.cardGradient,
        borderRadius: ARCBorders.radiusMd,
        border: Border.all(
          color: ARCColors.surfaceBorder.withOpacity(0.4),
          width: 0.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.12),
                    borderRadius: ARCBorders.radiusSm,
                  ),
                  child: Icon(icon, size: 16, color: color),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Text(
                  label.toUpperCase(),
                  style: ARCTypography.label.copyWith(
                    color: ARCColors.textMuted,
                  ),
                ),
              ),
              if (trend != null) trend!,
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                value,
                style: ARCTypography.data.copyWith(color: color),
              ),
              if (unit != null) ...[
                const SizedBox(width: 6),
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    unit!,
                    style: ARCTypography.bodySmall.copyWith(
                      color: ARCColors.textMuted,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// Status Indicator - Elegant status display
class StatusIndicator extends StatelessWidget {
  final bool isActive;
  final String label;
  final Color? activeColor;
  
  const StatusIndicator({
    super.key,
    required this.isActive,
    required this.label,
    this.activeColor,
  });
  
  @override
  Widget build(BuildContext context) {
    final color = isActive 
        ? (activeColor ?? ARCColors.success) 
        : ARCColors.textMuted;
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: ARCBorders.radiusSm,
        border: Border.all(
          color: color.withOpacity(0.3),
          width: 0.5,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              boxShadow: isActive ? [
                BoxShadow(
                  color: color.withOpacity(0.5),
                  blurRadius: 6,
                  spreadRadius: 1,
                ),
              ] : null,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: ARCTypography.caption.copyWith(
              color: color,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

/// Section Header - Elegant section divider
class SectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? action;
  
  const SectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.action,
  });
  
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
        top: ARCSpacing.xl,
        bottom: ARCSpacing.md,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: ARCTypography.subtitle.copyWith(
                    color: ARCColors.textPrimary,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    subtitle!,
                    style: ARCTypography.caption.copyWith(
                      color: ARCColors.textMuted,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (action != null) action!,
        ],
      ),
    );
  }
}

/// Tag/Chip - Elegant style
class BrutalTag extends StatelessWidget {
  final String label;
  final Color? color;
  final bool isSelected;
  final VoidCallback? onTap;
  
  const BrutalTag({
    super.key,
    required this.label,
    this.color,
    this.isSelected = false,
    this.onTap,
  });
  
  @override
  Widget build(BuildContext context) {
    final tagColor = color ?? ARCColors.primary;
    
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 8,
        ),
        decoration: BoxDecoration(
          color: isSelected ? tagColor.withOpacity(0.15) : Colors.transparent,
          borderRadius: ARCBorders.radiusSm,
          border: Border.all(
            color: isSelected ? tagColor.withOpacity(0.5) : ARCColors.surfaceBorder,
            width: isSelected ? 1 : 0.5,
          ),
        ),
        child: Text(
          label,
          style: ARCTypography.caption.copyWith(
            color: isSelected ? tagColor : ARCColors.textSecondary,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ),
    );
  }
}
