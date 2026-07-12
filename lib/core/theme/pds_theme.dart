import 'package:flutter/material.dart';

import 'pds_tokens.dart';

/// The app-wide ThemeData built from the design tokens.
///
/// Every Material widget — including the legacy screens that were written
/// before this design system existed — inherits its look from here, so the
/// whole app stays visually consistent without touching feature code.
abstract final class PdsTheme {
  static ThemeData get light {
    final scheme = ColorScheme.light(
      primary: PdsColors.primary,
      onPrimary: PdsColors.primaryForeground,
      secondary: PdsColors.accent,
      onSecondary: Colors.white,
      surface: PdsColors.card,
      onSurface: PdsColors.foreground,
      error: PdsColors.destructive,
      onError: PdsColors.destructiveForeground,
      outline: PdsColors.border,
      surfaceContainerHighest: PdsColors.muted,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: PdsColors.background,
      dividerColor: PdsColors.border,

      textTheme: const TextTheme(
        displaySmall: PdsType.h1,
        headlineMedium: PdsType.h2,
        headlineSmall: PdsType.h3,
        titleLarge: PdsType.h3,
        titleMedium: PdsType.h4,
        titleSmall: PdsType.label,
        bodyLarge: PdsType.body,
        bodyMedium: PdsType.body,
        bodySmall: PdsType.muted,
        labelLarge: PdsType.label,
        labelSmall: PdsType.overline,
      ),

      appBarTheme: const AppBarTheme(
        backgroundColor: PdsColors.primary,
        foregroundColor: PdsColors.primaryForeground,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: PdsColors.primaryForeground,
        ),
      ),

      cardTheme: CardThemeData(
        color: PdsColors.card,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: PdsRadius.lgBr,
          side: const BorderSide(color: PdsColors.border),
        ),
      ),

      // Button variants (shadcn): filled = primary, outlined = outline,
      // text = ghost. PdsButton adds the rest (secondary/destructive/link).
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: PdsColors.primary,
          foregroundColor: PdsColors.primaryForeground,
          disabledBackgroundColor: PdsColors.muted,
          disabledForegroundColor: PdsColors.mutedForeground,
          elevation: 0,
          minimumSize: const Size(64, 44),
          padding: const EdgeInsets.symmetric(horizontal: PdsSpacing.lg),
          shape: RoundedRectangleBorder(borderRadius: PdsRadius.mdBr),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: PdsColors.foreground,
          side: const BorderSide(color: PdsColors.border),
          minimumSize: const Size(64, 44),
          padding: const EdgeInsets.symmetric(horizontal: PdsSpacing.lg),
          shape: RoundedRectangleBorder(borderRadius: PdsRadius.mdBr),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: PdsColors.accent,
          minimumSize: const Size(48, 40),
          padding: const EdgeInsets.symmetric(horizontal: PdsSpacing.md),
          shape: RoundedRectangleBorder(borderRadius: PdsRadius.mdBr),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: PdsColors.card,
        hintStyle: const TextStyle(color: PdsColors.mutedForeground),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: PdsSpacing.lg,
          vertical: PdsSpacing.md,
        ),
        border: OutlineInputBorder(
          borderRadius: PdsRadius.mdBr,
          borderSide: const BorderSide(color: PdsColors.input),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: PdsRadius.mdBr,
          borderSide: const BorderSide(color: PdsColors.input),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: PdsRadius.mdBr,
          borderSide: const BorderSide(color: PdsColors.ring, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: PdsRadius.mdBr,
          borderSide: const BorderSide(color: PdsColors.destructive),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: PdsRadius.mdBr,
          borderSide: const BorderSide(color: PdsColors.destructive, width: 2),
        ),
      ),

      listTileTheme: ListTileThemeData(
        iconColor: PdsColors.mutedForeground,
        textColor: PdsColors.foreground,
        shape: RoundedRectangleBorder(borderRadius: PdsRadius.mdBr),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: PdsSpacing.lg),
      ),

      drawerTheme: const DrawerThemeData(
        backgroundColor: PdsColors.card,
        surfaceTintColor: Colors.transparent,
      ),

      dialogTheme: DialogThemeData(
        backgroundColor: PdsColors.card,
        shape: RoundedRectangleBorder(borderRadius: PdsRadius.lgBr),
        titleTextStyle: PdsType.h3,
        contentTextStyle: PdsType.body,
      ),

      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: PdsColors.foreground,
        contentTextStyle:
            const TextStyle(fontSize: 14, color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: PdsRadius.mdBr),
      ),

      chipTheme: ChipThemeData(
        backgroundColor: PdsColors.secondary,
        labelStyle: PdsType.small,
        side: BorderSide.none,
        shape: RoundedRectangleBorder(borderRadius: PdsRadius.pill),
      ),

      dividerTheme: const DividerThemeData(
        color: PdsColors.border,
        thickness: 1,
        space: 1,
      ),

      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: PdsColors.accent,
      ),

      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: PdsColors.primary,
        foregroundColor: PdsColors.primaryForeground,
        shape: RoundedRectangleBorder(borderRadius: PdsRadius.lgBr),
      ),

      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: PdsColors.card,
        shape: const RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(PdsRadius.lg)),
        ),
      ),

      tabBarTheme: const TabBarThemeData(
        labelColor: PdsColors.primary,
        unselectedLabelColor: PdsColors.mutedForeground,
        indicatorColor: PdsColors.primary,
      ),
    );
  }
}
