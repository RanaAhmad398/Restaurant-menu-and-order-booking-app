import 'package:flutter/material.dart';

/// Colours taken from the MFC logo, plus the food itself.
abstract final class Mfc {
  static const red = Color(0xFFE70101);
  static const deepRed = Color(0xFFB80000);
  static const ink = Color(0xFF000000);
  static const white = Color(0xFFFFFFFF);
  static const tray = Color(0xFFF3F3F3);
  static const line = Color(0xFFDCDCDC);
  static const muted = Color(0xFF5C5C5C);
  static const crust = Color(0xFFF0A13A);
  static const leaf = Color(0xFF1F7A3D);
}

/// Heavy condensed type, like the side of a chicken bucket.
TextStyle shout(double size, {Color color = Mfc.ink, bool italic = false}) => TextStyle(
  fontFamily: 'RobotoCondensed',
  fontWeight: FontWeight.w700,
  fontStyle: italic ? FontStyle.italic : FontStyle.normal,
  fontSize: size,
  height: 1.05,
  letterSpacing: -size * .012,
  color: color,
);

ThemeData mfcTheme() {
  const scheme = ColorScheme.light(
    primary: Mfc.red,
    onPrimary: Mfc.white,
    secondary: Mfc.ink,
    onSecondary: Mfc.white,
    surface: Mfc.white,
    onSurface: Mfc.ink,
    error: Mfc.deepRed,
  );
  const button = RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(10)));
  OutlineInputBorder field(Color color, double width) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(10),
    borderSide: BorderSide(color: color, width: width),
  );
  return ThemeData(
    colorScheme: scheme,
    // Material spaces letters out by default; Roboto reads better without it.
    typography: Typography.material2021(englishLike: Typography.englishLike2021.apply(letterSpacingFactor: 0)),
    fontFamily: 'Roboto',
    scaffoldBackgroundColor: Mfc.white,
    splashFactory: InkSparkle.constantTurbulenceSeedSplashFactory,
    appBarTheme: AppBarTheme(
      backgroundColor: Mfc.white,
      surfaceTintColor: Colors.transparent,
      foregroundColor: Mfc.ink,
      centerTitle: false,
      titleTextStyle: shout(24),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: button,
        minimumSize: const Size(64, 52),
        textStyle: shout(18),
        disabledBackgroundColor: Mfc.line,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: button,
        foregroundColor: Mfc.ink,
        side: const BorderSide(color: Mfc.ink, width: 1.5),
        minimumSize: const Size(64, 48),
        textStyle: shout(17),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: Mfc.red,
        textStyle: const TextStyle(fontFamily: 'Roboto', fontWeight: FontWeight.w700),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      errorMaxLines: 3,
      filled: true,
      fillColor: Mfc.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      border: field(Mfc.line, 1.5),
      enabledBorder: field(Mfc.line, 1.5),
      focusedBorder: field(Mfc.ink, 2),
      errorBorder: field(Mfc.red, 1.5),
      focusedErrorBorder: field(Mfc.red, 2),
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Mfc.ink,
      actionTextColor: Mfc.crust,
    ),
  );
}

/// True when the customer has asked their device to cut down on motion.
bool calm(BuildContext context) => MediaQuery.disableAnimationsOf(context);
