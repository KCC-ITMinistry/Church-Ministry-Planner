import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Brand Colors
  static const Color primaryOrange = Color(0xFFFF820D); //Color(0xFFFF9800); // Main brand color (Buttons, active states, highlights)
  static const Color webOrange = Color(0xFFFF6D00); // Secondary brand color (Gradients, secondary accents)
  static const Color deepCharcoal = Color(0xFF121212); // Dark Mode Background Base
  static const Color mediumGrey = Color(0xFF424242); // Dark Mode Gradient Start
  static const Color lightGrey = Color(0xFFE0E0E0); // Light Mode Neutral
  static const Color lightThemeBase = Color(0xFFEBEBEB); // Light Mode Background

  static const Color white = Colors.white; // Text on Dark Backgrounds, Light Mode Background
  static const Color black = Colors.black; // Text on Light Backgrounds
  static const Color accentBlue = Colors.blueAccent; // Info states, Links
  static const Color accentGreen = Colors.greenAccent; // Success states, Online status
  static const Color errorRed = Colors.redAccent; // Error states, Delete actions, Validation errors

  // Semantic Colors for Glass/Dialogs
  static const Color darkCardBg = Color(0xFF1E1E1E); // Opaque background for Dialogs/Cards in Dark Mode
  static const Color lightCardBg = Colors.white; // Opaque background for Dialogs/Cards in Light Mode
  
  // ... (lines 16-24 omitted for brevity)

  // Background Gradient
  static BoxDecoration getBackgroundDecoration(BuildContext context) {
    final theme = Theme.of(context);
    final extension = theme.extension<AppThemeExtension>();

    // 1. Check for Glass Theme Gradient
    if (extension?.backgroundGradient != null) {
      return BoxDecoration(
        gradient: extension!.backgroundGradient,
      );
    }
    
    // 2. Legacy/Standard Theme logic
    if (theme.brightness == Brightness.light) {
      // Check if it's "Plain" theme (solid off-white is set in scaffoldBackgroundColor, 
      // but getting background decoration usually implies full screen cover)
      // For Plain theme, we might just want solid color same as scaffold.
       if (extension?.isGlassEnabled == false) {
         return BoxDecoration(color: theme.scaffoldBackgroundColor);
       }
      
      return const BoxDecoration(
        color: lightThemeBase, 
      );
    }
    
    // Default Dark Theme Gradient
    return BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
         mediumGrey, 
         const Color(0xFF303030), 
         const Color(0xFF1C1C1C), 
        ],
        stops: const [0.0, 0.5, 1.0],
      ),
    );
  }

  // Common Icon Theme
  static const IconThemeData _iconTheme = IconThemeData(
    size: 28, 
    color: primaryOrange, // Default icon color
  );

  // Light Theme
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      primaryColor: primaryOrange,
      scaffoldBackgroundColor: lightThemeBase,
      iconTheme: _iconTheme,
      cardColor: lightCardBg, // White cards to contrast with light grey background
      dialogTheme: const DialogThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent, // Remove M3 tint
      ),
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryOrange,
        brightness: Brightness.light,
        primary: primaryOrange,
        secondary: webOrange,
        surface: lightThemeBase, // Base surface color
        onPrimary: white, // Text on primary buttons
        onSurface: black, // Text on background
      ),
      textTheme: GoogleFonts.outfitTextTheme(
        ThemeData.light().textTheme,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: black,
        elevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(size: 28, color: black),
        systemOverlayStyle: SystemUiOverlayStyle.dark, // Force black status bar icons
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryOrange,
          foregroundColor: white,
          elevation: 5,
          shadowColor: primaryOrange.withValues(alpha: 0.4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: mediumGrey.withValues(alpha: 0.05), // Light grey fill for inputs
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: mediumGrey.withValues(alpha: 0.2)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: mediumGrey.withValues(alpha: 0.2)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primaryOrange, width: 2),
        ),
        labelStyle: TextStyle(color: black.withValues(alpha: 0.6)),
        prefixIconColor: primaryOrange,
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 70,
        backgroundColor: Colors.transparent,
        indicatorColor: primaryOrange.withValues(alpha: 0.2),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(size: 30, color: primaryOrange);
          }
          return const IconThemeData(size: 28, color: mediumGrey);
        }),
        labelTextStyle: WidgetStateProperty.all(
          const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
        ),
      ),
    );
  }

  // Dark Theme
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      primaryColor: primaryOrange,
      scaffoldBackgroundColor: deepCharcoal, // Set to dark color so AppBar uses it
      iconTheme: _iconTheme,
      cardColor: darkCardBg, // Opaque dark grey for Dialogs, Cards
      dialogTheme: const DialogThemeData(
        backgroundColor: darkCardBg, 
        surfaceTintColor: Colors.transparent,
      ),
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryOrange,
        brightness: Brightness.dark,
        primary: primaryOrange,
        secondary: webOrange,
        surface: Colors.transparent, // Keep transparent for main background
        onPrimary: black,
        onSurface: white,
      ),
      textTheme: GoogleFonts.outfitTextTheme(
        ThemeData.dark().textTheme,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: white,
        elevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(size: 28, color: white),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 70,
        backgroundColor: Colors.transparent,
        indicatorColor: primaryOrange.withValues(alpha: 0.2),
        iconTheme: WidgetStateProperty.resolveWith((states) {
           if (states.contains(WidgetState.selected)) {
            return const IconThemeData(size: 30, color: primaryOrange);
          }
          return const IconThemeData(size: 28, color: Colors.white70);
        }),
        labelTextStyle: WidgetStateProperty.all(
          const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryOrange,
          foregroundColor: black,
          elevation: 8,
          shadowColor: primaryOrange.withValues(alpha: 0.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.05), // Subtle glass effect
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primaryOrange, width: 2),
        ),
        labelStyle: TextStyle(color: Colors.white.withValues(alpha: 0.7)),
        prefixIconColor: primaryOrange,
      ),
    );
  }

  // Gradient Purple Theme
  static ThemeData get gradientPurpleTheme {
    return darkTheme.copyWith(
      extensions: [
        AppThemeExtension(
          isGlassEnabled: true,
          blurAmount: 15,
          backgroundGradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF2E0249), // Deep Purple
              Color(0xFF570A57), // Purple
              Color(0xFFA91079), // Pink/Magenta
            ],
          ),
          containerShadow: null, 
        ),
      ],
      scaffoldBackgroundColor: Colors.transparent,
      cardColor: Colors.white.withValues(alpha: 0.1),
      dialogTheme: DialogThemeData(
        backgroundColor: const Color(0xFF1E1E1E).withValues(alpha: 0.9), // More opaque (was 0.8)
        surfaceTintColor: Colors.transparent,
      ),
      inputDecorationTheme: darkTheme.inputDecorationTheme.copyWith(
        fillColor: Colors.white.withValues(alpha: 0.1),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
        ),
      ),
    );
  }

  // Gradient Cyan Theme (Renamed from Cyan)
  static ThemeData get gradientCyanTheme {
    return darkTheme.copyWith(
      extensions: [
        AppThemeExtension(
          isGlassEnabled: true,
          blurAmount: 15,
          backgroundGradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF0F2027), // Deep Dark Blue
              Color(0xFF203A43), // Medium Blue Grey
              Color(0xFF2C5364), // Lighter Blue Grey
            ],
          ),
          containerShadow: null,
        ),
      ],
      scaffoldBackgroundColor: Colors.transparent,
      cardColor: Colors.white.withValues(alpha: 0.1),
      dialogTheme: DialogThemeData(
        backgroundColor: const Color(0xFF1E1E1E).withValues(alpha: 0.9), // More opaque (was 0.8)
        surfaceTintColor: Colors.transparent,
      ),
      inputDecorationTheme: darkTheme.inputDecorationTheme.copyWith(
        fillColor: Colors.white.withValues(alpha: 0.1),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
        ),
      ),
    );
  }

  // Rainbow Theme
  static ThemeData get rainbowTheme {
    return darkTheme.copyWith(
      extensions: [
        AppThemeExtension(
          isGlassEnabled: true,
          blurAmount: 30, // High blur
          backgroundGradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF4158D0), 
              Color(0xFFC850C0), 
              Color(0xFFFFCC70),
            ],
          ),
          containerShadow: null,
        ),
      ],
      scaffoldBackgroundColor: Colors.transparent,
      cardColor: Colors.white.withValues(alpha: 0.08), 
      dialogTheme: DialogThemeData(
        backgroundColor: const Color(0xFF1E1E1E).withValues(alpha: 0.85), // More opaque (was 0.7)
        surfaceTintColor: Colors.transparent,
      ),
      inputDecorationTheme: darkTheme.inputDecorationTheme.copyWith(
        fillColor: Colors.white.withValues(alpha: 0.15),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.3)),
        ),
      ),
    );
  }

  // Gradient Blue Theme (Renamed from Glassmorphic) - Light Glass
  static ThemeData get gradientBlueTheme {
    return lightTheme.copyWith(
      extensions: [
        AppThemeExtension(
          isGlassEnabled: true,
          blurAmount: 20,
          backgroundGradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFE0F7FA), // Light Cyan
              Color(0xFFB3E5FC), // Light Blue
              Color(0xFF81D4FA), // Light Blue 200
            ],
          ),
          containerShadow: null,
        ),
      ],
      scaffoldBackgroundColor: Colors.transparent,
      cardColor: Colors.white.withValues(alpha: 0.4), 
      dialogTheme: DialogThemeData(
        backgroundColor: Colors.white.withValues(alpha: 0.9), // More opaque (was 0.8)
        surfaceTintColor: Colors.transparent,
        titleTextStyle: const TextStyle(color: Colors.black, fontSize: 20, fontWeight: FontWeight.bold),
      ),
      appBarTheme: lightTheme.appBarTheme.copyWith(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.black,
      ),
      inputDecorationTheme: lightTheme.inputDecorationTheme.copyWith(
        fillColor: Colors.white.withValues(alpha: 0.5),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.6)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.6)),
        ),
      ),
    );
  }

  // Glassmorphic Theme (Liquid Glass) - Refined
  static ThemeData get glassmorphicTheme {
    return darkTheme.copyWith( 
      extensions: [
        AppThemeExtension(
          isGlassEnabled: true,
          blurAmount: 5.0, // Low blur for "clearer" water/magnifying glass look
          backgroundGradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF01579B), // Light Blue 900 (Deep Dark Blue)
              Color(0xFF039BE5), // Light Blue 600 (Medium Blue)
              Color(0xFF4FC3F7), // Light Blue 300 (Light Blue)
            ],
            stops: [0.0, 0.5, 1.0],
          ),
          containerShadow: [
             BoxShadow(
              color: Colors.black.withValues(alpha: 0.1), // Subtle drop shadow
              offset: Offset(0, 10),
              blurRadius: 20,
              spreadRadius: -5,
            ),
          ],
          glassGradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white.withValues(alpha: 0.15), // Top reflection (Simulates light)
              Colors.white.withValues(alpha: 0.05), // Clear middle
            ],
            stops: const [0.0, 1.0],
          ),
          borderGradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white.withValues(alpha: 0.6), // Strong white edge highlight
              Colors.white.withValues(alpha: 0.1), // Fades out
              Colors.white.withValues(alpha: 0.05), // Almost invisible
              Colors.white.withValues(alpha: 0.3), // Bottom reflection
            ],
            stops: const [0.0, 0.4, 0.6, 1.0],
          ),
        ),
      ],
      scaffoldBackgroundColor: Colors.transparent,
      
      // Liquid Glass Card Style: Almost invisible fill, strong border
      cardColor: Colors.white.withValues(alpha: 0.02), 
      
      dialogTheme: DialogThemeData(
        backgroundColor: Colors.transparent, // Handled by glass container usually, but for native dialogs:
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.4), width: 1.5), 
        ),
      ),
      appBarTheme: darkTheme.appBarTheme.copyWith(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
      ),
      inputDecorationTheme: darkTheme.inputDecorationTheme.copyWith(
        fillColor: Colors.white.withValues(alpha: 0.05),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.3)),
        ),
      ),
    );
  }

  // Plain Blue Theme (Renamed from Light Blue) - Solid
  static ThemeData get plainBlueTheme {
    return lightTheme.copyWith(
      extensions: [
        AppThemeExtension(
          isGlassEnabled: false, 
          // Solid background, no gradient
          backgroundGradient: null,
          backgroundColor: const Color(0xFFEBF8FF), // Light Blue solid
          containerShadow: [
             BoxShadow(
              color: Color(0x1A000000), 
              offset: Offset(0, 4),
              blurRadius: 12,
              spreadRadius: 0,
            ),
          ],
        ),
      ],
      scaffoldBackgroundColor: const Color(0xFFEBF8FF), 
      cardColor: Colors.white,
      appBarTheme: lightTheme.appBarTheme.copyWith(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.black,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
      ),
      inputDecorationTheme: lightTheme.inputDecorationTheme.copyWith(
         filled: true,
         fillColor: Colors.white,
         border: OutlineInputBorder(
           borderRadius: BorderRadius.circular(12),
           borderSide: const BorderSide(color: Color(0xFFB3E5FC)),
         ),
      ),
    );
  }

  // Plain Theme (Minimalist White)
  static ThemeData get plainTheme {
    return lightTheme.copyWith(
      extensions: [
        const AppThemeExtension(
          isGlassEnabled: false,
          containerShadow: [
             BoxShadow(
              color: Color(0x1A000000), // Black 10%
              offset: Offset(0, 4),
              blurRadius: 12,
              spreadRadius: 0,
            ),
          ],
        ),
      ],
      scaffoldBackgroundColor: const Color(0xFFF2F2F7), // iOS default background
      cardColor: Colors.white,
      appBarTheme: lightTheme.appBarTheme.copyWith(
        backgroundColor: Colors.white, // Solid white app bar
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.black.withValues(alpha: 0.05),
        elevation: 1,
      ),
      // Opaque inputs
      inputDecorationTheme: lightTheme.inputDecorationTheme.copyWith(
         filled: true,
         fillColor: Colors.white,
         border: OutlineInputBorder(
           borderRadius: BorderRadius.circular(12),
           borderSide: const BorderSide(color: Color(0xFFE5E5EA)),
         ),
         enabledBorder: OutlineInputBorder(
           borderRadius: BorderRadius.circular(12),
           borderSide: const BorderSide(color: Color(0xFFE5E5EA)),
         ),
      ),
    );
  }
}

// Extension to control custom theme properties
class AppThemeExtension extends ThemeExtension<AppThemeExtension> {
  final bool isGlassEnabled;
  final double blurAmount;
  final List<BoxShadow>? containerShadow;
  final Gradient? backgroundGradient;
  final Color? backgroundColor;
  final Gradient? glassGradient;
  final Gradient? borderGradient;

  const AppThemeExtension({
    required this.isGlassEnabled,
    this.blurAmount = 10.0,
    this.containerShadow,
    this.backgroundGradient,
    this.backgroundColor,
    this.glassGradient,
    this.borderGradient,
  });

  @override
  ThemeExtension<AppThemeExtension> copyWith({
    bool? isGlassEnabled,
    double? blurAmount,
    List<BoxShadow>? containerShadow,
    Gradient? backgroundGradient,
    Color? backgroundColor,
    Gradient? glassGradient,
    Gradient? borderGradient,
  }) {
    return AppThemeExtension(
      isGlassEnabled: isGlassEnabled ?? this.isGlassEnabled,
      blurAmount: blurAmount ?? this.blurAmount,
      containerShadow: containerShadow ?? this.containerShadow,
      backgroundGradient: backgroundGradient ?? this.backgroundGradient,
      backgroundColor: backgroundColor ?? this.backgroundColor,
      glassGradient: glassGradient ?? this.glassGradient,
      borderGradient: borderGradient ?? this.borderGradient,
    );
  }

  @override
  ThemeExtension<AppThemeExtension> lerp(ThemeExtension<AppThemeExtension>? other, double t) {
    if (other is! AppThemeExtension) {
      return this;
    }
    return AppThemeExtension(
      isGlassEnabled: t < 0.5 ? isGlassEnabled : other.isGlassEnabled,
      blurAmount: lerpDouble(blurAmount, other.blurAmount, t) ?? blurAmount,
      containerShadow: BoxShadow.lerpList(containerShadow, other.containerShadow, t),
      backgroundGradient: backgroundGradient,
      backgroundColor: Color.lerp(backgroundColor, other.backgroundColor, t),
      glassGradient: Gradient.lerp(glassGradient, other.glassGradient, t),
      borderGradient: Gradient.lerp(borderGradient, other.borderGradient, t),
    );
  }
}
