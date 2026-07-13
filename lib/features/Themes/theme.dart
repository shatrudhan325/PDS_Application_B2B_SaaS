// UNUSED — commented out 2026-07-13, no remaining imports anywhere in the app.
// Superseded during the GetX -> flutter_bloc re-architecture. Safe to delete;
// kept here (disabled) for reference. See MEMORY.md / pds-app-rearchitecture notes.
/*
// import 'package:flutter/material.dart';
// import 'package:get/get.dart';
// import 'package:shared_preferences/shared_preferences.dart';

// class ThemeConfig {
//   static final lightTheme = ThemeData(
//     brightness: Brightness.light,
//     primaryColor: const Color(0xFF1A57D8),
//     scaffoldBackgroundColor: const Color(0xFFF4F6FA),
//     cardColor: Colors.white,
//     appBarTheme: const AppBarTheme(
//       backgroundColor: Color(0xFF1A57D8),
//       foregroundColor: Colors.white,
//     ),
//   );

//   static final darkTheme = ThemeData(
//     brightness: Brightness.dark,
//     primaryColor: const Color(0xFF1A57D8),
//     scaffoldBackgroundColor: const Color(0xFF121212),
//     cardColor: const Color(0xFF1E1E1E),
//     appBarTheme: const AppBarTheme(
//       backgroundColor: Color(0xFF1A1A1A),
//       foregroundColor: Colors.white,
//     ),
//   );
// }

// class ThemeService {
//   final _key = 'isDarkMode';

//   Future<bool> _loadThemeFromStorage() async {
//     final prefs = await SharedPreferences.getInstance();
//     return prefs.getBool(_key) ?? false;
//   }

//   Future<ThemeMode> get themeMode async =>
//       await _loadThemeFromStorage() ? ThemeMode.dark : ThemeMode.light;

//   void switchTheme() async {
//     final prefs = await SharedPreferences.getInstance();
//     if (Get.isDarkMode) {
//       Get.changeThemeMode(ThemeMode.light);
//       await prefs.setBool(_key, false);
//     } else {
//       Get.changeThemeMode(ThemeMode.dark);
//       await prefs.setBool(_key, true);
//     }
//   }
// }
*/
