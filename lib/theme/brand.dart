import 'package:flutter/material.dart';

/// Wizard brand colors. Everything else in the UI derives from the color
/// scheme built from these, so changing the look is a change in this file.
class Brand {
  static const Color seed = Color(0xFF0F766E); // deep teal
  static const Color accent = Color(0xFFF59E0B); // amber

  /// Fixed series color for charts (same in light and dark).
  static const Color chart = Color(0xFF14B8A6);

  static ColorScheme scheme(Brightness b) {
    final base = ColorScheme.fromSeed(seedColor: seed, brightness: b);
    final dark = b == Brightness.dark;
    return base.copyWith(
      secondary: dark ? const Color(0xFFFBBF24) : accent,
      onSecondary: const Color(0xFF1F1300),
      secondaryContainer: dark ? const Color(0xFF4A3300) : const Color(0xFFFFEFC7),
      onSecondaryContainer: dark ? const Color(0xFFFFE2A3) : const Color(0xFF3D2A00),
    );
  }
}

/// The same look as the Wizard admin dashboard: teal brand, flat bordered
/// cards, soft 6px corners, Inter with a Noto Sans Arabic fallback.
ThemeData buildBrandTheme(Brightness brightness) {
  final isDark = brightness == Brightness.dark;
  final scheme = Brand.scheme(brightness);
  OutlineInputBorder soft(Color c, [double w = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: BorderSide(color: c, width: w),
      );
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor:
        isDark ? const Color(0xFF0E1514) : const Color(0xFFF3F6F5),
    cardTheme: CardThemeData(
      elevation: 0,
      color: isDark ? const Color(0xFF16201F) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: scheme.outlineVariant),
      ),
    ),
    dividerTheme:
        DividerThemeData(color: scheme.outlineVariant, space: 1, thickness: 1),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surface,
      border: soft(scheme.outlineVariant),
      enabledBorder: soft(scheme.outlineVariant),
      focusedBorder: soft(scheme.primary, 1.5),
      errorBorder: soft(scheme.error),
      focusedErrorBorder: soft(scheme.error, 1.5),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
    ),
    dialogTheme: DialogThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
    fontFamily: 'Inter',
    fontFamilyFallback: const ['Noto Sans Arabic'],
  );
}
