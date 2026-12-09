import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../constants/colors.dart';

/// Tipografía global de la aplicación (Outfit para títulos, Figtree para cuerpo).
class AppTypography {
  AppTypography._();

  static TextStyle headline1({Color? color, FontWeight? fontWeight}) =>
      GoogleFonts.outfit(
        fontSize: 32,
        fontWeight: fontWeight ?? FontWeight.bold,
        color: color ?? black,
      );

  static TextStyle headline2({Color? color, FontWeight? fontWeight}) =>
      GoogleFonts.outfit(
        fontSize: 24,
        fontWeight: fontWeight ?? FontWeight.w600,
        color: color ?? black,
      );

  static TextStyle title({Color? color, FontWeight? fontWeight, double? size}) =>
      GoogleFonts.outfit(
        fontSize: size ?? 18,
        fontWeight: fontWeight ?? FontWeight.w600,
        letterSpacing: -0.18,
        color: color ?? black,
      );

  static TextStyle body({Color? color, FontWeight? fontWeight, double? size}) =>
      GoogleFonts.figtree(
        fontSize: size ?? 15,
        fontWeight: fontWeight ?? FontWeight.normal,
        color: color ?? black,
      );

  static TextStyle caption({Color? color, FontWeight? fontWeight}) =>
      GoogleFonts.figtree(
        fontSize: 12,
        fontWeight: fontWeight ?? FontWeight.w400,
        color: color ?? grey,
      );
}

/// Tema Material 3 basado en el diseño de EVA.
class AppTheme {
  AppTheme._();

  static ThemeData get lightTheme => ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: containerBg,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryColor,
          primary: primaryColor,
          secondary: secondaryColor,
          surface: white,
        ),
        appBarTheme: AppBarTheme(
          elevation: 0,
          centerTitle: true,
          backgroundColor: white,
          foregroundColor: black,
          scrolledUnderElevation: 0,
          titleTextStyle: AppTypography.title(),
        ),
        dropdownMenuTheme: DropdownMenuThemeData(
          textStyle: GoogleFonts.outfit(
            color: black,
            fontSize: 16,
            letterSpacing: -0.16,
            fontWeight: FontWeight.w400,
          ),
        ),
        dialogTheme: DialogThemeData(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          backgroundColor: white,
        ),
      );
}
