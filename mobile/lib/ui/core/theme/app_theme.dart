import 'package:flutter/material.dart';

/// Unified Agrinex farmer-first palette combining:
/// - Emerald (#0F5C45), White (#FFFFFF), Tangerine (#F28C28)
/// - Bottle Green (#0F372B), Bone (#EFE7DA), Vermilion (#E8302B)
/// - Sage Green (#87A96B), Walnut Brown (#5A3E2B), Amber Glow (#D5851F)
class AppTheme {
  static const Color bottleGreen = Color(0xFF0F372B);
  static const Color emerald = Color(0xFF0F5C45);
  static const Color bone = Color(0xFFEFE7DA);
  static const Color boneLight = Color(0xFFF7F2EA);
  static const Color pureWhite = Color(0xFFFFFFFF);

  static const Color tangerine = Color(0xFFF28C28);
  static const Color amberGlow = Color(0xFFD5851F);
  static const Color vermilion = Color(0xFFE8302B);
  static const Color sageGreen = Color(0xFF87A96B);
  static const Color walnutBrown = Color(0xFF5A3E2B);

  // Semantic aliases kept consistent across screens
  static const Color primaryGreen = emerald;
  static const Color accentGreen = sageGreen;
  static const Color warmAmber = amberGlow;
  static const Color alertRed = vermilion;
  static const Color skyBlue = emerald;
  static const Color surfaceBg = boneLight;
  static const Color cardBg = pureWhite;
  static const Color textDark = bottleGreen;
  static const Color textMuted = walnutBrown;

  static ThemeData lightTheme() {
    return ThemeData(
      useMaterial3: true,
      colorScheme: const ColorScheme.light(
        primary: emerald,
        onPrimary: pureWhite,
        primaryContainer: bone,
        onPrimaryContainer: bottleGreen,
        secondary: tangerine,
        onSecondary: pureWhite,
        secondaryContainer: Color(0xFFFDE6CE),
        onSecondaryContainer: walnutBrown,
        tertiary: sageGreen,
        error: vermilion,
        surface: boneLight,
        onSurface: bottleGreen,
      ),
      scaffoldBackgroundColor: boneLight,
      appBarTheme: const AppBarTheme(
        backgroundColor: bottleGreen,
        foregroundColor: pureWhite,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: pureWhite,
          fontSize: 20,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.2,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: pureWhite,
        indicatorColor: emerald.withValues(alpha: 0.14),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            color: selected ? bottleGreen : walnutBrown.withValues(alpha: 0.75),
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? emerald : walnutBrown.withValues(alpha: 0.65),
          );
        }),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: tangerine,
        foregroundColor: pureWhite,
      ),
      cardTheme: CardThemeData(
        color: pureWhite,
        elevation: 1,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: walnutBrown.withValues(alpha: 0.14)),
        ),
        margin: const EdgeInsets.symmetric(vertical: 6),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: bone,
        labelStyle: const TextStyle(
            color: bottleGreen, fontWeight: FontWeight.w700, fontSize: 12),
        side: BorderSide(color: walnutBrown.withValues(alpha: 0.16)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: emerald,
          foregroundColor: pureWhite,
          minimumSize: const Size(48, 52),
          elevation: 0,
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: bottleGreen,
          backgroundColor: pureWhite,
          minimumSize: const Size(48, 50),
          side: const BorderSide(color: emerald, width: 1.5),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: pureWhite,
        labelStyle:
            const TextStyle(color: walnutBrown, fontWeight: FontWeight.w600),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: walnutBrown.withValues(alpha: 0.25)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: emerald, width: 2),
        ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      tabBarTheme: const TabBarThemeData(
        labelColor: pureWhite,
        unselectedLabelColor: Color(0xFFD5E2DC),
        indicatorColor: tangerine,
        indicatorSize: TabBarIndicatorSize.tab,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? pureWhite : walnutBrown),
        trackColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? emerald : bone),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: tangerine,
        linearTrackColor: bone,
      ),
      textTheme: const TextTheme(
        headlineSmall: TextStyle(
            fontSize: 22, fontWeight: FontWeight.w800, color: bottleGreen),
        titleLarge: TextStyle(
            fontSize: 19, fontWeight: FontWeight.w800, color: bottleGreen),
        titleMedium: TextStyle(
            fontSize: 16, fontWeight: FontWeight.w700, color: bottleGreen),
        bodyLarge: TextStyle(
            fontSize: 16, fontWeight: FontWeight.w500, color: bottleGreen),
        bodyMedium: TextStyle(fontSize: 14, color: walnutBrown),
      ),
    );
  }
}
