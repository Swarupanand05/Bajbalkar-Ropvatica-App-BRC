import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants/consultant_colors.dart';

class ConsultantTheme {
  @visibleForTesting
  static bool useSystemFonts = false;

  static ThemeData get lightTheme => ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        primaryColor: ConsultantColors.primary,
        scaffoldBackgroundColor: ConsultantColors.backgroundLight,
        colorScheme: const ColorScheme.light(
          primary: ConsultantColors.primary,
          secondary: ConsultantColors.emerald,
          surface: ConsultantColors.surfaceLight,
          error: ConsultantColors.warningRed,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: ConsultantColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: false,
          iconTheme: IconThemeData(color: Colors.white),
        ),
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: Colors.white,
          selectedItemColor: ConsultantColors.primary,
          unselectedItemColor: ConsultantColors.textSecondary,
          type: BottomNavigationBarType.fixed,
          elevation: 8,
          selectedLabelStyle: TextStyle(fontWeight: FontWeight.w700, fontSize: 11),
          unselectedLabelStyle: TextStyle(fontSize: 11),
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 1,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        textTheme: (useSystemFonts
                ? ThemeData.light().textTheme
                : GoogleFonts.interTextTheme(ThemeData.light().textTheme))
            .apply(
          bodyColor: ConsultantColors.textPrimary,
          displayColor: ConsultantColors.textPrimary,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: ConsultantColors.primary,
            foregroundColor: Colors.white,
            elevation: 2,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
            textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: ConsultantColors.primary, width: 2),
          ),
          filled: true,
          fillColor: Colors.white,
        ),
        chipTheme: ChipThemeData(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          backgroundColor: ConsultantColors.backgroundLight,
          selectedColor: ConsultantColors.primary.withValues(alpha: 0.15),
          labelStyle: const TextStyle(fontSize: 12),
        ),
      );

  static ThemeData get darkTheme => ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        primaryColor: ConsultantColors.primaryLight,
        scaffoldBackgroundColor: ConsultantColors.backgroundDark,
        colorScheme: const ColorScheme.dark(
          primary: ConsultantColors.primaryLight,
          secondary: ConsultantColors.emeraldLight,
          surface: ConsultantColors.surfaceDark,
          error: ConsultantColors.warningRed,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: ConsultantColors.primaryDark,
          foregroundColor: Colors.white,
          elevation: 0,
        ),
        textTheme: useSystemFonts
            ? ThemeData.dark().textTheme
            : GoogleFonts.interTextTheme(ThemeData.dark().textTheme),
      );
}
