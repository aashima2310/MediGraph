import 'package:flutter/material.dart';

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

  static const headerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF3B1FC4), violet, Color(0xFF8B5CF6)],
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
  static ThemeData get light {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.violet,
        primary: AppColors.violet,
        secondary: AppColors.teal,
        surface: Colors.white,
        error: AppColors.danger,
      ),
      fontFamily: 'Outfit',
      fontFamilyFallback: const ['NotoSansDevanagari'],
      scaffoldBackgroundColor: AppColors.background,
    );
    return base.copyWith(
      textTheme: base.textTheme.apply(
        bodyColor: AppColors.ink,
        displayColor: AppColors.ink,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.input),
          borderSide: const BorderSide(color: AppColors.lilac),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.input),
          borderSide: const BorderSide(color: AppColors.lilac),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.input),
          borderSide: const BorderSide(color: AppColors.violet, width: 2),
        ),
        contentPadding: const EdgeInsets.all(16),
      ),
    );
  }
}
