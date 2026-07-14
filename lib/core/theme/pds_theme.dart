import 'package:flutter/material.dart';

import 'pds_tokens.dart';

/// The app-wide ThemeData built from the design tokens.
///
/// Every Material widget — including the legacy screens that were written
/// before this design system existed — inherits its look from here, so the
/// whole app stays visually consistent without touching feature code.
///
/// [light] and [dark] are each built from a fixed [PdsPalette] (not the
/// dynamic [PdsColors] getters) so both variants exist simultaneously and
/// correctly regardless of which mode happens to be active — Flutter itself
/// picks between them per `MaterialApp.themeMode`.
abstract final class PdsTheme {
  static ThemeData get light => _build(PdsPalette.light, Brightness.light);
  static ThemeData get dark => _build(PdsPalette.dark, Brightness.dark);

  static ThemeData _build(PdsPalette p, Brightness brightness) {
    final scheme = ColorScheme(
      brightness: brightness,
      primary: p.primary,
      onPrimary: p.primaryForeground,
      secondary: p.accent,
      onSecondary: Colors.white,
      surface: p.card,
      onSurface: p.foreground,
      error: p.destructive,
      onError: p.destructiveForeground,
      outline: p.border,
      surfaceContainerHighest: p.muted,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: p.background,
      dividerColor: p.border,

      textTheme: TextTheme(
        displaySmall: TextStyle(
          fontSize: 30,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.5,
          color: p.foreground,
        ),
        headlineMedium: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
          color: p.foreground,
        ),
        headlineSmall: TextStyle(
            fontSize: 20, fontWeight: FontWeight.w600, color: p.foreground),
        titleLarge: TextStyle(
            fontSize: 20, fontWeight: FontWeight.w600, color: p.foreground),
        titleMedium: TextStyle(
            fontSize: 17, fontWeight: FontWeight.w600, color: p.foreground),
        titleSmall: TextStyle(
            fontSize: 14, fontWeight: FontWeight.w500, color: p.foreground),
        bodyLarge: TextStyle(fontSize: 15, color: p.foreground),
        bodyMedium: TextStyle(fontSize: 15, color: p.foreground),
        bodySmall: TextStyle(fontSize: 13, color: p.mutedForeground),
        labelLarge: TextStyle(
            fontSize: 14, fontWeight: FontWeight.w500, color: p.foreground),
        labelSmall: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.1,
          color: p.mutedForeground,
        ),
      ),

      appBarTheme: AppBarTheme(
        backgroundColor: p.primary,
        foregroundColor: p.primaryForeground,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: p.primaryForeground,
        ),
      ),

      cardTheme: CardThemeData(
        color: p.card,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: PdsRadius.lgBr,
          side: BorderSide(color: p.border),
        ),
      ),

      // Button variants (shadcn): filled = primary, outlined = outline,
      // text = ghost. PdsButton adds the rest (secondary/destructive/link).
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: p.primary,
          foregroundColor: p.primaryForeground,
          disabledBackgroundColor: p.muted,
          disabledForegroundColor: p.mutedForeground,
          elevation: 0,
          minimumSize: const Size(64, 44),
          padding: const EdgeInsets.symmetric(horizontal: PdsSpacing.lg),
          shape: RoundedRectangleBorder(borderRadius: PdsRadius.mdBr),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.foreground,
          side: BorderSide(color: p.border),
          minimumSize: const Size(64, 44),
          padding: const EdgeInsets.symmetric(horizontal: PdsSpacing.lg),
          shape: RoundedRectangleBorder(borderRadius: PdsRadius.mdBr),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.accent,
          minimumSize: const Size(48, 40),
          padding: const EdgeInsets.symmetric(horizontal: PdsSpacing.md),
          shape: RoundedRectangleBorder(borderRadius: PdsRadius.mdBr),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.card,
        hintStyle: TextStyle(color: p.mutedForeground),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: PdsSpacing.lg,
          vertical: PdsSpacing.md,
        ),
        border: OutlineInputBorder(
          borderRadius: PdsRadius.mdBr,
          borderSide: BorderSide(color: p.input),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: PdsRadius.mdBr,
          borderSide: BorderSide(color: p.input),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: PdsRadius.mdBr,
          borderSide: BorderSide(color: p.ring, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: PdsRadius.mdBr,
          borderSide: BorderSide(color: p.destructive),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: PdsRadius.mdBr,
          borderSide: BorderSide(color: p.destructive, width: 2),
        ),
      ),

      listTileTheme: ListTileThemeData(
        iconColor: p.mutedForeground,
        textColor: p.foreground,
        shape: RoundedRectangleBorder(borderRadius: PdsRadius.mdBr),
        contentPadding: const EdgeInsets.symmetric(horizontal: PdsSpacing.lg),
      ),

      drawerTheme: DrawerThemeData(
        backgroundColor: p.card,
        surfaceTintColor: Colors.transparent,
      ),

      dialogTheme: DialogThemeData(
        backgroundColor: p.card,
        shape: RoundedRectangleBorder(borderRadius: PdsRadius.lgBr),
        titleTextStyle: TextStyle(
            fontSize: 20, fontWeight: FontWeight.w600, color: p.foreground),
        contentTextStyle: TextStyle(fontSize: 15, color: p.foreground),
      ),

      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: p.foreground,
        contentTextStyle: TextStyle(fontSize: 14, color: p.background),
        shape: RoundedRectangleBorder(borderRadius: PdsRadius.mdBr),
      ),

      chipTheme: ChipThemeData(
        backgroundColor: p.secondary,
        labelStyle: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: p.foreground),
        side: BorderSide.none,
        shape: RoundedRectangleBorder(borderRadius: PdsRadius.pill),
      ),

      dividerTheme: DividerThemeData(
        color: p.border,
        thickness: 1,
        space: 1,
      ),

      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: p.accent,
      ),

      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: p.primary,
        foregroundColor: p.primaryForeground,
        shape: RoundedRectangleBorder(borderRadius: PdsRadius.lgBr),
      ),

      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.card,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(PdsRadius.lg)),
        ),
      ),

      tabBarTheme: TabBarThemeData(
        labelColor: p.primary,
        unselectedLabelColor: p.mutedForeground,
        indicatorColor: p.primary,
      ),
    );
  }
}
