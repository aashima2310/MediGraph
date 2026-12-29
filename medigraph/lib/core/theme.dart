import 'package:flutter/material.dart';

import 'display_preferences.dart';

abstract final class AppColors {
  static const ink = Color(0xFF1B1440);
  static const violet = Color(0xFF5B3DF5);
  static const pink = Color(0xFFFF6B8A);
  static const teal = Color(0xFF14B8A6);
  static const amber = Color(0xFFFFB020);
  static const background = Color(0xFFF6F5FF);
  static const mint = Color(0xFF5EEAD4);
  static const lilac = Color(0xFFC9C2F5);
  static const navActive = Color(0xFFEDE9FE);
  static const navInactive = Color(0xFF4A4568);
  static const highlight = Color(0xFFFFE45C);
  static const danger = Color(0xFFB4233F);

  static const darkBackground = Color(0xFF0E0B1F);
  static const darkSurface = Color(0xFF1A1533);
  static const darkSurfaceAlt = Color(0xFF231D45);
  static const darkBorder = Color(0xFF39306A);
  static const darkInk = Color(0xFFF5F3FF);
  static const darkMuted = Color(0xFFBDB6E2);

  static const headerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF3B1FC4), violet, Color(0xFF8B5CF6)],
    stops: [0, .55, 1],
  );
  static const darkHeaderGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF1C104A), Color(0xFF34208F), Color(0xFF5134C9)],
    stops: [0, .55, 1],
  );
  static const welcomeGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF2A138F), violet, pink],
    stops: [0, .6, 1],
  );
}

abstract final class AppSpacing {
  static const screen = 20.0;
  static const card = 16.0;
  static const gap = 12.0;
  static const small = 8.0;
}

abstract final class AppRadii {
  static const card = 22.0;
  static const header = 36.0;
  static const input = 16.0;
  static const iconTile = 15.0;
  static const nav = 28.0;
}

abstract final class AppMotion {
  static const press = Duration(milliseconds: 120);
  static const entry = Duration(milliseconds: 600);
  static const waveform = Duration(milliseconds: 800);
  static const links = Duration(seconds: 1);
  static const pulse = Duration(seconds: 2);
  static const float = Duration(seconds: 3);
  static const draw = Duration(milliseconds: 1600);
  static const mic = Duration(milliseconds: 1800);
}

abstract final class AppTextStyles {
  static const cardTitle = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
  );
  static const cardSubtitle = TextStyle(
    fontSize: 14,
    color: AppColors.navInactive,
  );
  static const section = TextStyle(
    color: AppColors.ink,
    fontSize: 20,
    fontWeight: FontWeight.w700,
  );
  static const button = TextStyle(
    fontFamily: 'Outfit',
    fontFamilyFallback: ['NotoSansDevanagari'],
    fontWeight: FontWeight.w600,
    fontSize: 16,
  );
  static const actionTile = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    color: AppColors.ink,
    height: 1.2,
  );
}

abstract final class AppTheme {
  static ThemeData get light => forPreferences(const DisplayPreferences());

  static FontWeight _boostWeight(FontWeight? weight, bool boldText) {
    final current = weight ?? FontWeight.w400;
    if (!boldText) return current;
    return switch (current.value) {
      <= 400 => FontWeight.w600,
      500 => FontWeight.w700,
      600 => FontWeight.w700,
      _ => FontWeight.w800,
    };
  }

  static TextStyle? _styleWithPrefs(
    TextStyle? style, {
    required bool boldText,
    required Color inkColor,
  }) {
    if (style == null) return null;
    return style.copyWith(
      fontWeight: _boostWeight(style.fontWeight, boldText),
      color: inkColor,
    );
  }

  static ThemeData forPreferences(DisplayPreferences prefs) {
    final isDark = prefs.darkMode;
    final ink = isDark
        ? (prefs.highContrast ? Colors.white : AppColors.darkInk)
        : (prefs.highContrast ? const Color(0xFF0D0926) : AppColors.ink);
    final surface = isDark
        ? (prefs.highContrast ? const Color(0xFF141029) : AppColors.darkSurface)
        : Colors.white;
    final scaffoldBg = isDark
        ? (prefs.highContrast ? const Color(0xFF070514) : AppColors.darkBackground)
        : (prefs.highContrast ? Colors.white : AppColors.background);
    final mutedBorder = isDark
        ? (prefs.highContrast ? const Color(0xFF8B7BFF) : AppColors.darkBorder)
        : (prefs.highContrast ? AppColors.violet : AppColors.lilac);
    final borderWidth = prefs.highContrast ? 1.8 : 1.0;

    final base = ThemeData(
      useMaterial3: true,
      brightness: isDark ? Brightness.dark : Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        brightness: isDark ? Brightness.dark : Brightness.light,
        seedColor: AppColors.violet,
        primary: isDark
            ? const Color(0xFF9B87FF)
            : (prefs.highContrast ? const Color(0xFF3B1FC4) : AppColors.violet),
        secondary: isDark
            ? const Color(0xFF2DD4BF)
            : (prefs.highContrast ? const Color(0xFF0F766E) : AppColors.teal),
        surface: surface,
        onSurface: ink,
        error: isDark ? const Color(0xFFFF7A96) : AppColors.danger,
      ),
      fontFamily: 'Outfit',
      fontFamilyFallback: const ['NotoSansDevanagari'],
      scaffoldBackgroundColor: scaffoldBg,
    );

    final applied = base.textTheme.apply(bodyColor: ink, displayColor: ink);
    final textTheme = applied.copyWith(
      displayLarge: _styleWithPrefs(applied.displayLarge, boldText: prefs.boldText, inkColor: ink),
      displayMedium: _styleWithPrefs(applied.displayMedium, boldText: prefs.boldText, inkColor: ink),
      displaySmall: _styleWithPrefs(applied.displaySmall, boldText: prefs.boldText, inkColor: ink),
      headlineLarge: _styleWithPrefs(applied.headlineLarge, boldText: prefs.boldText, inkColor: ink),
      headlineMedium: _styleWithPrefs(applied.headlineMedium, boldText: prefs.boldText, inkColor: ink),
      headlineSmall: _styleWithPrefs(applied.headlineSmall, boldText: prefs.boldText, inkColor: ink),
      titleLarge: _styleWithPrefs(applied.titleLarge, boldText: prefs.boldText, inkColor: ink),
      titleMedium: _styleWithPrefs(applied.titleMedium, boldText: prefs.boldText, inkColor: ink),
      titleSmall: _styleWithPrefs(applied.titleSmall, boldText: prefs.boldText, inkColor: ink),
      bodyLarge: _styleWithPrefs(applied.bodyLarge, boldText: prefs.boldText, inkColor: ink),
      bodyMedium: _styleWithPrefs(applied.bodyMedium, boldText: prefs.boldText, inkColor: ink),
      bodySmall: _styleWithPrefs(applied.bodySmall, boldText: prefs.boldText, inkColor: ink),
      labelLarge: _styleWithPrefs(applied.labelLarge, boldText: prefs.boldText, inkColor: ink),
      labelMedium: _styleWithPrefs(applied.labelMedium, boldText: prefs.boldText, inkColor: ink),
      labelSmall: _styleWithPrefs(applied.labelSmall, boldText: prefs.boldText, inkColor: ink),
    );

    return base.copyWith(
      textTheme: textTheme,
      cardTheme: CardThemeData(
        color: surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.card),
          side: prefs.highContrast || isDark
              ? BorderSide(color: mutedBorder, width: prefs.highContrast ? 1.5 : 1.0)
              : BorderSide.none,
        ),
      ),
      dialogTheme: DialogThemeData(backgroundColor: surface),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        labelStyle: TextStyle(color: isDark ? AppColors.darkMuted : AppColors.navInactive),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.input),
          borderSide: BorderSide(color: mutedBorder, width: borderWidth),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.input),
          borderSide: BorderSide(color: mutedBorder, width: borderWidth),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.input),
          borderSide: BorderSide(
            color: isDark ? const Color(0xFF9B87FF) : AppColors.violet,
            width: 2.2,
          ),
        ),
        contentPadding: const EdgeInsets.all(16),
      ),
    );
  }
}
