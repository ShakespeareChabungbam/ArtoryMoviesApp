import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class AppTheme {
  AppTheme._();

  static const background = Color(0xFF09090B);
  static const surface = Color(0xFF131316);
  static const elevated = Color(0xFF202024);
  static const ink = Color(0xFFF5F5F7);
  static const accent = Color(0xFFE50914);
  static const highlight = Color(0xFF361316);
  static const muted = Color(0xFFA1A1AA);
  static const line = Color(0xFF29292F);
  static const sport = Color(0xFFD8FF45);
  static const brand = accent;
  static const rating = Color(0xFF66CC8A);
  static const curve = Curves.easeOutCubic;
  static const bottomClearance = 64.0;

  static TextStyle display(double size, {Color color = ink}) => TextStyle(
        fontFamily: 'BarlowCondensed',
        fontSize: size,
        fontWeight: FontWeight.w800,
        height: 0.94,
        letterSpacing: -size * 0.025,
        color: color,
      );

  static TextStyle headline(double size, {Color color = ink}) => TextStyle(
        fontSize: size,
        fontWeight: FontWeight.w800,
        height: 1.04,
        letterSpacing: -size * 0.045,
        color: color,
      );

  static const eyebrow = TextStyle(
    fontSize: 10,
    fontWeight: FontWeight.w600,
    letterSpacing: 1.5,
    color: muted,
  );

  static Duration motion(BuildContext context, [int milliseconds = 280]) =>
      MediaQuery.of(context).disableAnimations
          ? Duration.zero
          : Duration(milliseconds: milliseconds);

  static double gutter(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return width >= 1200 ? 60 : (width >= 650 ? 36 : 20);
  }

  /// Space at the end of a tab's scroll view. Includes the height of the
  /// translucent bottom navigation that content scrolls behind.
  static double bottomInset(BuildContext context) =>
      bottomClearance + MediaQuery.paddingOf(context).bottom;

  static int gridColumns(double width) => (width / 185).floor().clamp(2, 7);

  static ThemeData get dark {
    final apple = defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS;
    final text = ThemeData.dark().textTheme.apply(
          fontFamily: apple ? 'CupertinoSystemText' : 'Roboto',
          bodyColor: ink,
          displayColor: ink,
        );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: background,
      colorScheme: const ColorScheme.dark(
        primary: accent,
        onPrimary: Colors.white,
        surface: surface,
        onSurface: ink,
        secondary: ink,
        onSecondary: background,
      ),
      textTheme: text,
      appBarTheme: const AppBarTheme(
        backgroundColor: background,
        foregroundColor: ink,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
      ),
      iconTheme: const IconThemeData(color: ink),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: accent),
      dividerTheme: const DividerThemeData(
        color: line,
        thickness: 1,
      ),
      textSelectionTheme: const TextSelectionThemeData(cursorColor: accent),
      // One look for every search box and dropdown in the app.
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: elevated,
        hintStyle: const TextStyle(color: muted, fontSize: 13),
        labelStyle: const TextStyle(color: muted),
        prefixIconColor: muted,
        suffixIconColor: muted,
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: line.withValues(alpha: 0.8))),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: ink, width: 1.2)),
      ),
      splashFactory: NoSplash.splashFactory,
    );
  }
}
