import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  static const bg = Color(0xFF0B0B0F);
  static const surface = Color(0xFF17171C);
  static const surface2 = Color(0xFF22222A);
  static const border = Color(0xFF2E2E38);
  static const red = Color(0xFFE10600);
  static const muted = Color(0xFF9A9AA8);
  static const text = Color(0xFFFFFFFF);
  static const gold = Color(0xFFF5C542);
  static const silver = Color(0xFFC0C0C8);
  static const bronze = Color(0xFFCD7F32);
}

class AppText {
  static TextStyle overline([Color color = AppColors.red]) => GoogleFonts.inter(
    fontSize: 11, height: 14/11, fontWeight: FontWeight.w700,
    letterSpacing: .88, color: color,
  );
  static TextStyle titleLarge([Color color = AppColors.text]) => GoogleFonts.inter(
    fontSize: 28, height: 34/28, fontWeight: FontWeight.w700, color: color,
  );
  static TextStyle titleMedium([Color color = AppColors.text]) => GoogleFonts.inter(
    fontSize: 20, height: 26/20, fontWeight: FontWeight.w700, color: color,
  );
  static TextStyle label([Color color = AppColors.text]) => GoogleFonts.inter(
    fontSize: 15, height: 20/15, fontWeight: FontWeight.w600, color: color,
  );
  static TextStyle body([Color color = AppColors.text]) => GoogleFonts.inter(
    fontSize: 14, height: 20/14, fontWeight: FontWeight.w400, color: color,
  );
  static TextStyle caption([Color color = AppColors.muted]) => GoogleFonts.inter(
    fontSize: 12, height: 16/12, fontWeight: FontWeight.w500, color: color,
  );
  static TextStyle mono(double size, {Color color = AppColors.text, FontWeight weight = FontWeight.w600}) =>
      GoogleFonts.robotoMono(fontSize: size, fontWeight: weight, color: color);
}

ThemeData buildTheme() => ThemeData(
  brightness: Brightness.dark,
  useMaterial3: true,
  scaffoldBackgroundColor: AppColors.bg,
  colorScheme: const ColorScheme.dark(
    primary: AppColors.red,
    surface: AppColors.surface,
    onSurface: AppColors.text,
  ),
  textSelectionTheme: const TextSelectionThemeData(cursorColor: AppColors.red),
  dividerColor: AppColors.border,
  splashColor: AppColors.red.withValues(alpha: .08),
  highlightColor: Colors.transparent,
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: AppColors.surface,
    hintStyle: AppText.body(AppColors.muted),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: AppColors.border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: AppColors.red),
    ),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
  ),
);
