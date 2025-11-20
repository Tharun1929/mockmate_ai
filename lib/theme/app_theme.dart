import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Dark theme color palette with blue/purple glowing accents
  static const Color primaryColor = Color(0xFF3B82F6); // Bright blue for accents
  static const Color primaryVariant = Color(0xFF6366F1); // Indigo blue
  static const Color primaryLight = Color(0xFF60A5FA); // Light blue
  static const Color secondaryColor = Color(0xFF8B5CF6); // Purple accent
  static const Color accentColor = Color(0xFF8B5CF6); // Violet 500
  static const Color successColor = Color(0xFF10B981); // Emerald 500
  static const Color warningColor = Color(0xFFF59E0B); // Amber 500
  static const Color errorColor = Color(0xFFEF4444); // Red 500
  static const Color infoColor = Color(0xFF06B6D4); // Cyan 500
  
  // Dark background colors
  static const Color backgroundColor = Color(0xFF0B0E1A); // Very dark blue-black
  static const Color surfaceColor = Color(0xFF1A1F2E); // Dark surface
  static const Color cardColor = Color(0xFF1E2330); // Dark card
  static const Color textPrimary = Color(0xFFFFFFFF); // White text
  static const Color textSecondary = Color(0xFF94A3B8); // Light grey
  static const Color textTertiary = Color(0xFF64748B); // Medium grey
  static const Color borderColor = Color(0xFF2D3441); // Dark border
  
  // Glassmorphism colors for dark theme with glow effects
  static const Color glassBackgroundColor = Color(0x1AFFFFFF); // 10% opacity white
  static const Color glassBorderColor = Color(0x33FFFFFF); // 20% opacity white
  static const Color glassShadowColor = Color(0x333B82F6); // 20% opacity blue with glow
  static const Color glassGlowColor = Color(0x4D3B82F6); // 30% opacity blue for glow
  
  // Glassmorphism colors for light theme (more subtle)
  static const Color lightGlassBackgroundColor = Color(0x40FFFFFF); // 25% opacity white
  static const Color lightGlassBorderColor = Color(0x20000000); // 12% opacity black
  static const Color lightGlassShadowColor = Color(0x10000000); // 6% opacity black
  static const Color lightGlassGlowColor = Color(0x08000000); // 3% opacity black
  
  // Enhanced gradients for dark theme with glowing effects
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0B0E1A), Color(0xFF1A1F2E), Color(0xFF1E2330)],
  );
  
  static const LinearGradient blueGlowGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF3B82F6), Color(0xFF6366F1), Color(0xFF8B5CF6)],
  );
  
  static const LinearGradient cardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0x1AFFFFFF), Color(0x0DFFFFFF)],
  );
  
  // Light theme gradient - white and dark blue
  static const LinearGradient lightPrimaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFFFFF), Color(0xFFF8F9FA), Color(0xFFE8F4FD)],
  );

  // Light theme colors - white and dark blue
  static const Color lightBackgroundColor = Color(0xFFFFFFFF); // Pure white
  static const Color lightSurfaceColor = Color(0xFFF8F9FA); // Light grey-white
  static const Color lightCardColor = Color(0xFFFFFFFF); // White cards
  static const Color lightTextPrimary = Color(0xFF1E293B); // Dark blue-grey text
  static const Color lightTextSecondary = Color(0xFF475569); // Medium blue-grey
  static const Color lightTextTertiary = Color(0xFF94A3B8); // Light blue-grey
  static const Color lightBorderColor = Color(0xFFE2E8F0); // Light border
  static const Color lightPrimaryColor = Color(0xFF2563EB); // Dark blue primary
  static const Color lightSecondaryColor = Color(0xFF0EA5E9); // Sky blue secondary

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: lightPrimaryColor,
        brightness: Brightness.light,
        primary: lightPrimaryColor,
        secondary: lightSecondaryColor,
        surface: lightSurfaceColor,
        error: errorColor,
        background: lightBackgroundColor,
      ),
      
      // Enhanced typography with better hierarchy - LIGHT THEME
      textTheme: GoogleFonts.interTextTheme().copyWith(
        displayLarge: GoogleFonts.inter(
          fontSize: 40,
          fontWeight: FontWeight.w800,
          color: lightTextPrimary,
          height: 1.2,
        ),
        displayMedium: GoogleFonts.inter(
          fontSize: 32,
          fontWeight: FontWeight.w700,
          color: lightTextPrimary,
          height: 1.2,
        ),
        displaySmall: GoogleFonts.inter(
          fontSize: 28,
          fontWeight: FontWeight.w700,
          color: lightTextPrimary,
          height: 1.2,
        ),
        headlineLarge: GoogleFonts.inter(
          fontSize: 24,
          fontWeight: FontWeight.w700,
          color: lightTextPrimary,
          height: 1.3,
        ),
        headlineMedium: GoogleFonts.inter(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: lightTextPrimary,
          height: 1.3,
        ),
        headlineSmall: GoogleFonts.inter(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: lightTextPrimary,
          height: 1.4,
        ),
        titleLarge: GoogleFonts.inter(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: lightTextPrimary,
          height: 1.4,
        ),
        titleMedium: GoogleFonts.inter(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: lightTextPrimary,
          height: 1.4,
        ),
        titleSmall: GoogleFonts.inter(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: lightTextSecondary,
          height: 1.4,
        ),
        bodyLarge: GoogleFonts.inter(
          fontSize: 16,
          fontWeight: FontWeight.normal,
          color: lightTextPrimary,
          height: 1.5,
        ),
        bodyMedium: GoogleFonts.inter(
          fontSize: 14,
          fontWeight: FontWeight.normal,
          color: lightTextPrimary,
          height: 1.5,
        ),
        bodySmall: GoogleFonts.inter(
          fontSize: 12,
          fontWeight: FontWeight.normal,
          color: lightTextSecondary,
          height: 1.5,
        ),
        labelLarge: GoogleFonts.inter(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: lightTextPrimary,
          height: 1.5,
          letterSpacing: 0.5,
        ),
        labelMedium: GoogleFonts.inter(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: lightTextSecondary,
          height: 1.5,
          letterSpacing: 0.5,
        ),
        labelSmall: GoogleFonts.inter(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: lightTextSecondary,
          height: 1.5,
          letterSpacing: 0.5,
        ),
      ),
      
      // Enhanced AppBar with subtle elevation and refined styling - LIGHT THEME
      appBarTheme: AppBarTheme(
        backgroundColor: lightSurfaceColor,
        foregroundColor: lightTextPrimary,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: GoogleFonts.inter(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: lightTextPrimary,
        ),
        iconTheme: const IconThemeData(color: lightTextPrimary),
        actionsIconTheme: const IconThemeData(color: lightTextPrimary),
      ),
      
      // Enhanced Card Theme with better depth and rounded corners - LIGHT THEME
      cardTheme: const CardThemeData(
        color: lightCardColor,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(16)),
        ),
        margin: EdgeInsets.all(8),
        shadowColor: Color(0x1A000000),
      ),
      
      // Enhanced Elevated Button with refined styling - LIGHT THEME
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: lightPrimaryColor,
          foregroundColor: Colors.white,
          elevation: 4,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
          shadowColor: lightPrimaryColor.withOpacity(0.3),
          minimumSize: const Size(double.infinity, 56),
        ).copyWith(
          elevation: const WidgetStatePropertyAll(4),
          overlayColor: const WidgetStatePropertyAll(Colors.white12),
        ),
      ),
      
      // Enhanced Outlined Button with refined styling - LIGHT THEME
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: lightPrimaryColor,
          side: BorderSide(color: lightPrimaryColor.withOpacity(0.5), width: 1.5),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
          minimumSize: const Size(double.infinity, 56),
        ).copyWith(
          overlayColor: WidgetStatePropertyAll(lightPrimaryColor.withOpacity(0.1)),
        ),
      ),
      
      // Enhanced Text Button with refined styling - LIGHT THEME
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: lightPrimaryColor,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          textStyle: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ).copyWith(
          overlayColor: WidgetStatePropertyAll(lightPrimaryColor.withOpacity(0.1)),
        ),
      ),
      
      // Enhanced Input Decoration with better visual hierarchy - LIGHT THEME
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: lightSurfaceColor,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: lightBorderColor, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: lightBorderColor, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: lightPrimaryColor, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: errorColor, width: 2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: errorColor, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        hintStyle: GoogleFonts.inter(
          color: lightTextSecondary,
          fontSize: 14,
        ),
        labelStyle: GoogleFonts.inter(
          color: lightTextSecondary,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
      ),
      
      // Enhanced Scaffold Background - LIGHT THEME
      scaffoldBackgroundColor: lightBackgroundColor,
      
      // Enhanced Divider Theme
      dividerTheme: const DividerThemeData(
        color: lightBorderColor,
        thickness: 1,
        space: 1,
      ),
      
      // Enhanced Icon Theme
      iconTheme: const IconThemeData(
        color: lightTextPrimary,
        size: 24,
      ),
    );
  }
  
  static const Color _darkBg = Color(0xFF0B1222); // very dark blue
  static const Color _darkSurface = Color(0xFF0F172A); // slate 900
  static const Color _darkCard = Color(0xFF111827); // gray 900
  static const Color _darkTextPrimary = Colors.white;
  static const Color _darkTextSecondary = Color(0xFF94A3B8); // slate 400
  static const Color _darkBorder = Color(0xFF1F2937); // gray 800
  
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryColor,
        brightness: Brightness.dark,
        primary: primaryVariant,
        secondary: secondaryColor,
        surface: _darkSurface,
        error: errorColor,
      ),
      scaffoldBackgroundColor: _darkBg,
      textTheme: GoogleFonts.interTextTheme().apply(
        bodyColor: _darkTextPrimary,
        displayColor: _darkTextPrimary,
      ).copyWith(
        bodySmall: GoogleFonts.inter(color: _darkTextSecondary),
        labelMedium: GoogleFonts.inter(color: _darkTextSecondary),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: _darkSurface,
        foregroundColor: _darkTextPrimary,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: GoogleFonts.inter(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: _darkTextPrimary,
        ),
      ),
      cardTheme: const CardThemeData(
        color: _darkCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(16)),
        ),
        margin: EdgeInsets.all(8),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryVariant,
          foregroundColor: Colors.white,
          elevation: 2,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          shadowColor: primaryVariant.withOpacity(0.2),
          minimumSize: const Size(double.infinity, 56),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.white,
          side: const BorderSide(color: _darkBorder, width: 1.5),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          minimumSize: const Size(double.infinity, 56),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primaryVariant,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          textStyle: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: _darkSurface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: _darkBorder, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: _darkBorder, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: primaryVariant, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: errorColor, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        hintStyle: GoogleFonts.inter(color: _darkTextSecondary, fontSize: 14),
        labelStyle: GoogleFonts.inter(color: _darkTextSecondary, fontSize: 14, fontWeight: FontWeight.w500),
      ),
      dividerTheme: const DividerThemeData(color: _darkBorder, thickness: 1, space: 1),
      iconTheme: const IconThemeData(color: Colors.white, size: 24),
    );
  }
  
  // Enhanced glass container decoration with glow effects for dark theme
  static BoxDecoration get glassBoxDecoration {
    return BoxDecoration(
      color: cardColor.withOpacity(0.6),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(
        color: glassBorderColor,
        width: 1.5,
      ),
      boxShadow: [
        BoxShadow(
          color: glassGlowColor,
          blurRadius: 20,
          spreadRadius: 0,
          offset: const Offset(0, 4),
        ),
        BoxShadow(
          color: Colors.black.withOpacity(0.3),
          blurRadius: 15,
          offset: const Offset(0, 8),
        ),
      ],
    );
  }
  
  // Subtle glass container decoration for light theme
  static BoxDecoration get lightGlassBoxDecoration {
    return BoxDecoration(
      color: lightGlassBackgroundColor,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(
        color: lightGlassBorderColor,
        width: 1,
      ),
      boxShadow: [
        BoxShadow(
          color: lightGlassShadowColor,
          blurRadius: 10,
          spreadRadius: 0,
          offset: const Offset(0, 2),
        ),
        BoxShadow(
          color: lightGlassGlowColor,
          blurRadius: 5,
          offset: const Offset(0, 1),
        ),
      ],
    );
  }
  
  // Strong glass effect for important UI elements with blue glow
  static BoxDecoration get strongGlassBoxDecoration {
    return BoxDecoration(
      color: cardColor.withOpacity(0.8),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(
        color: primaryColor.withOpacity(0.3),
        width: 1.5,
      ),
      boxShadow: [
        BoxShadow(
          color: primaryColor.withOpacity(0.4),
          blurRadius: 30,
          spreadRadius: 2,
          offset: const Offset(0, 8),
        ),
        BoxShadow(
          color: Colors.black.withOpacity(0.4),
          blurRadius: 20,
          offset: const Offset(0, 12),
        ),
      ],
    );
  }
  
  // Subtle strong glass effect for light theme
  static BoxDecoration get lightStrongGlassBoxDecoration {
    return BoxDecoration(
      color: lightGlassBackgroundColor,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(
        color: lightPrimaryColor.withOpacity(0.2),
        width: 1.5,
      ),
      boxShadow: [
        BoxShadow(
          color: lightPrimaryColor.withOpacity(0.1),
          blurRadius: 15,
          spreadRadius: 1,
          offset: const Offset(0, 4),
        ),
        BoxShadow(
          color: lightGlassShadowColor,
          blurRadius: 10,
          offset: const Offset(0, 6),
        ),
      ],
    );
  }
  
  // Subtle card decoration for secondary elements
  static BoxDecoration get subtleCardDecoration {
    return BoxDecoration(
      color: surfaceColor.withOpacity(0.5),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color: borderColor,
        width: 1,
      ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.2),
          blurRadius: 10,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }
  
  // Subtle card decoration for light theme
  static BoxDecoration get lightSubtleCardDecoration {
    return BoxDecoration(
      color: lightSurfaceColor.withOpacity(0.7),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color: lightBorderColor,
        width: 1,
      ),
      boxShadow: [
        BoxShadow(
          color: lightGlassShadowColor,
          blurRadius: 8,
          offset: const Offset(0, 2),
        ),
      ],
    );
  }
  
  // Glowing button decoration
  static BoxDecoration get glowingButtonDecoration {
    return BoxDecoration(
      gradient: blueGlowGradient,
      borderRadius: BorderRadius.circular(16),
      boxShadow: [
        BoxShadow(
          color: primaryColor.withOpacity(0.5),
          blurRadius: 20,
          spreadRadius: 2,
          offset: const Offset(0, 6),
        ),
      ],
    );
  }
  
  // Subtle glowing button decoration for light theme
  static BoxDecoration get lightGlowingButtonDecoration {
    return BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [lightPrimaryColor, lightSecondaryColor],
      ),
      borderRadius: BorderRadius.circular(16),
      boxShadow: [
        BoxShadow(
          color: lightPrimaryColor.withOpacity(0.3),
          blurRadius: 15,
          spreadRadius: 1,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }
}