import 'package:flutter/material.dart';

class AppTheme {
  AppTheme._();

  static const Color red = Color(0xFFC41E3A);
  static const Color darkRed = Color(0xFF8B0000);
  static const Color yellow = Color(0xFFFFD700);
  static const Color black = Colors.black;
  static const Color white = Colors.white;
  static const Color lightBackground = Colors.white;
  static const Color lightSurface = Colors.white;
  static const Color darkBackground = Colors.black;
  static const Color darkSurface = Color(0xFF121212);

  static final ThemeData lightTheme = ThemeData(
    brightness: Brightness.light,
    colorScheme: const ColorScheme(
      brightness: Brightness.light,
      primary: red,
      onPrimary: white,
      secondary: yellow,
      onSecondary: black,
      background: lightBackground,
      onBackground: black,
      surface: lightSurface,
      onSurface: black,
      error: Colors.red,
      onError: white,
    ),
    scaffoldBackgroundColor: lightBackground,
    appBarTheme: const AppBarTheme(
      backgroundColor: red,
      foregroundColor: white,
      surfaceTintColor: red,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: red,
        foregroundColor: white,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: red),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: red,
      ),
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      selectedItemColor: red,
      unselectedItemColor: Colors.grey,
      backgroundColor: lightBackground,
    ),
    useMaterial3: true,
  );

  static final ThemeData darkTheme = ThemeData(
    brightness: Brightness.dark,
    colorScheme: const ColorScheme(
      brightness: Brightness.dark,
      primary: red,
      onPrimary: white,
      secondary: yellow,
      onSecondary: black,
      background: darkBackground,
      onBackground: white,
      surface: darkSurface,
      onSurface: white,
      error: Colors.redAccent,
      onError: white,
    ),
    scaffoldBackgroundColor: darkBackground,
    canvasColor: darkBackground,
    cardColor: darkSurface,
    dialogBackgroundColor: darkSurface,
    appBarTheme: const AppBarTheme(
      backgroundColor: black,
      foregroundColor: white,
      surfaceTintColor: black,
      elevation: 0,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: red,
        foregroundColor: white,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: yellow),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: white,
        side: const BorderSide(color: white),
      ),
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      selectedItemColor: red,
      unselectedItemColor: Colors.grey,
      backgroundColor: black,
    ),
    useMaterial3: true,
  );
}

final ValueNotifier<ThemeMode> appThemeModeNotifier = ValueNotifier(ThemeMode.light);

void toggleAppThemeMode() {
  appThemeModeNotifier.value =
      appThemeModeNotifier.value == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
}
