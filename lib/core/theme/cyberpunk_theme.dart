import 'package:flutter/material.dart';

/// Central colour palette for GhostScan.
/// Always reference these constants instead of hard-coding hex values in widgets.
class CyberpunkColors {
  CyberpunkColors._();

  static const Color background = Color(0xFF0A0E1A);
  static const Color surface = Color(0xFF111827);
  static const Color surfaceVariant = Color(0xFF1A2235);
  static const Color border = Color(0xFF1F2937);

  static const Color primary = Color(0xFF00FFB2); // neon cyan-green  → 2.4 GHz
  static const Color secondary = Color(0xFF7B2FFF); // electric purple → 5 GHz
  static const Color dual = Color(
    0xFF00D4FF,
  ); // electric azure      → dual-band
  static const Color warning = Color(0xFFFF6B35); // neon orange
  static const Color danger = Color(0xFFFF3864); // neon red

  static const Color textPrimary = Color(0xFFE8EAF6);
  static const Color textSecondary = Color(0xFF6B7280);
}

/// Builds the app-wide [ThemeData].
/// Fonts fall back to the system monospace / sans-serif until the
/// JetBrainsMono / Inter TTF files are added to assets/fonts/
/// and the `fonts:` section in pubspec.yaml is uncommented.
class CyberpunkTheme {
  CyberpunkTheme._();

  static ThemeData get data {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: CyberpunkColors.background,

      colorScheme: const ColorScheme.dark(
        surface: CyberpunkColors.surface,
        primary: CyberpunkColors.primary,
        secondary: CyberpunkColors.secondary,
        error: CyberpunkColors.danger,
        onSurface: CyberpunkColors.textPrimary,
        onPrimary: CyberpunkColors.background,
        onSecondary: CyberpunkColors.textPrimary,
        onError: CyberpunkColors.textPrimary,
      ),

      // JetBrainsMono is used for data values (IPs, hex, ports).
      // Inter is used for all UI labels.
      // Until fonts are bundled these map to system fallbacks.
      fontFamily: 'Inter',

      textTheme: const TextTheme(
        // Monospace data labels
        displayLarge: TextStyle(
          fontFamily: 'JetBrainsMono',
          color: CyberpunkColors.textPrimary,
          letterSpacing: -0.5,
        ),
        displayMedium: TextStyle(
          fontFamily: 'JetBrainsMono',
          color: CyberpunkColors.textPrimary,
        ),
        displaySmall: TextStyle(
          fontFamily: 'JetBrainsMono',
          color: CyberpunkColors.textPrimary,
        ),
        labelLarge: TextStyle(
          fontFamily: 'JetBrainsMono',
          color: CyberpunkColors.textSecondary,
          fontSize: 12,
        ),
        labelMedium: TextStyle(
          fontFamily: 'JetBrainsMono',
          color: CyberpunkColors.textSecondary,
          fontSize: 11,
        ),
        labelSmall: TextStyle(
          fontFamily: 'JetBrainsMono',
          color: CyberpunkColors.textSecondary,
          fontSize: 10,
        ),

        // UI titles / body
        headlineLarge: TextStyle(
          fontFamily: 'Inter',
          fontWeight: FontWeight.w700,
          color: CyberpunkColors.textPrimary,
        ),
        headlineMedium: TextStyle(
          fontFamily: 'Inter',
          fontWeight: FontWeight.w600,
          color: CyberpunkColors.textPrimary,
        ),
        headlineSmall: TextStyle(
          fontFamily: 'Inter',
          fontWeight: FontWeight.w600,
          color: CyberpunkColors.textPrimary,
        ),
        titleLarge: TextStyle(
          fontFamily: 'Inter',
          fontWeight: FontWeight.w600,
          color: CyberpunkColors.textPrimary,
          fontSize: 18,
        ),
        titleMedium: TextStyle(
          fontFamily: 'Inter',
          fontWeight: FontWeight.w500,
          color: CyberpunkColors.textPrimary,
        ),
        titleSmall: TextStyle(
          fontFamily: 'Inter',
          fontWeight: FontWeight.w500,
          color: CyberpunkColors.textSecondary,
        ),
        bodyLarge: TextStyle(
          fontFamily: 'Inter',
          color: CyberpunkColors.textPrimary,
        ),
        bodyMedium: TextStyle(
          fontFamily: 'Inter',
          color: CyberpunkColors.textPrimary,
        ),
        bodySmall: TextStyle(
          fontFamily: 'Inter',
          color: CyberpunkColors.textSecondary,
          fontSize: 12,
        ),
      ),

      appBarTheme: const AppBarTheme(
        backgroundColor: CyberpunkColors.background,
        foregroundColor: CyberpunkColors.textPrimary,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          fontFamily: 'Inter',
          fontWeight: FontWeight.w600,
          fontSize: 18,
          color: CyberpunkColors.textPrimary,
          letterSpacing: 0.4,
        ),
      ),

      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: CyberpunkColors.surface,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        elevation: 0,
        height: 64,
        indicatorColor: CyberpunkColors.primary.withAlpha(30),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(
              color: CyberpunkColors.primary,
              size: 22,
            );
          }
          return const IconThemeData(
            color: CyberpunkColors.textSecondary,
            size: 22,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const TextStyle(
              fontFamily: 'Inter',
              fontWeight: FontWeight.w600,
              fontSize: 11,
              color: CyberpunkColors.primary,
            );
          }
          return const TextStyle(
            fontFamily: 'Inter',
            fontWeight: FontWeight.w400,
            fontSize: 11,
            color: CyberpunkColors.textSecondary,
          );
        }),
      ),

      cardTheme: CardThemeData(
        color: CyberpunkColors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: CyberpunkColors.border),
        ),
      ),

      dividerTheme: const DividerThemeData(
        color: CyberpunkColors.border,
        thickness: 1,
        space: 1,
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: CyberpunkColors.primary,
          foregroundColor: CyberpunkColors.background,
          textStyle: const TextStyle(
            fontFamily: 'Inter',
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: CyberpunkColors.primary,
          side: const BorderSide(color: CyberpunkColors.primary),
          textStyle: const TextStyle(
            fontFamily: 'Inter',
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: CyberpunkColors.primary,
          textStyle: const TextStyle(
            fontFamily: 'Inter',
            fontWeight: FontWeight.w500,
          ),
        ),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: CyberpunkColors.surfaceVariant,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: CyberpunkColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: CyberpunkColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(
            color: CyberpunkColors.primary,
            width: 1.5,
          ),
        ),
        hintStyle: const TextStyle(color: CyberpunkColors.textSecondary),
        labelStyle: const TextStyle(color: CyberpunkColors.textSecondary),
      ),
    );
  }
}
