import 'package:flutter/material.dart';

import 'pds_theme_controller.dart';

/// One concrete set of token colors (shadcn's background/foreground pairs,
/// muted, accent, destructive, border/input/ring). [PdsPalette.light] and
/// [PdsPalette.dark] are the only two instances that exist; [PdsTheme] builds
/// a ThemeData from each, and [PdsColors] picks between them at read time.
class PdsPalette {
  const PdsPalette({
    required this.primary,
    required this.primaryForeground,
    required this.accent,
    required this.accentSoft,
    required this.background,
    required this.foreground,
    required this.card,
    required this.cardForeground,
    required this.secondary,
    required this.secondaryForeground,
    required this.muted,
    required this.mutedForeground,
    required this.border,
    required this.input,
    required this.ring,
    required this.destructive,
    required this.destructiveForeground,
    required this.destructiveSoft,
    required this.success,
    required this.successSoft,
    required this.warning,
    required this.warningSoft,
  });

  final Color primary;
  final Color primaryForeground;
  final Color accent;
  final Color accentSoft;
  final Color background;
  final Color foreground;
  final Color card;
  final Color cardForeground;
  final Color secondary;
  final Color secondaryForeground;
  final Color muted;
  final Color mutedForeground;
  final Color border;
  final Color input;
  final Color ring;
  final Color destructive;
  final Color destructiveForeground;
  final Color destructiveSoft;
  final Color success;
  final Color successSoft;
  final Color warning;
  final Color warningSoft;

  static const light = PdsPalette(
    primary: Color(0xFF003060), // PDS navy
    primaryForeground: Color(0xFFF8FAFC),
    accent: Color(0xFF1A57D8), // action blue
    accentSoft: Color(0xFFE8F1FF),
    background: Color(0xFFFAFAFA), // zinc-50 scaffold
    foreground: Color(0xFF09090B), // zinc-950 text
    card: Color(0xFFFFFFFF),
    cardForeground: Color(0xFF09090B),
    secondary: Color(0xFFF4F4F5), // zinc-100
    secondaryForeground: Color(0xFF18181B), // zinc-900
    muted: Color(0xFFF4F4F5),
    mutedForeground: Color(0xFF71717A), // zinc-500
    border: Color(0xFFE4E4E7), // zinc-200
    input: Color(0xFFE4E4E7),
    ring: Color(0xFF1A57D8), // == accent
    destructive: Color(0xFFDC2626), // red-600
    destructiveForeground: Color(0xFFFEF2F2),
    destructiveSoft: Color(0xFFFEE2E2),
    success: Color(0xFF059669), // emerald-600
    successSoft: Color(0xFFD1FAE5),
    warning: Color(0xFFD97706), // amber-600
    warningSoft: Color(0xFFFEF3C7),
  );

  static const dark = PdsPalette(
    primary: Color(0xFF2C5FA8), // lightened navy — needs contrast on near-black
    primaryForeground: Color(0xFFF8FAFC),
    accent: Color(0xFF5B9DFF), // lightened action blue
    accentSoft: Color(0xFF13294D),
    background: Color(0xFF09090B), // zinc-950 scaffold
    foreground: Color(0xFFFAFAFA), // zinc-50 text
    card: Color(0xFF18181B), // zinc-900
    cardForeground: Color(0xFFFAFAFA),
    secondary: Color(0xFF27272A), // zinc-800
    secondaryForeground: Color(0xFFFAFAFA),
    muted: Color(0xFF27272A),
    mutedForeground: Color(0xFFA1A1AA), // zinc-400
    border: Color(0xFF3F3F46), // zinc-700
    input: Color(0xFF3F3F46),
    ring: Color(0xFF5B9DFF), // == accent
    destructive: Color(0xFFF87171), // red-400
    destructiveForeground: Color(0xFF450A0A),
    destructiveSoft: Color(0xFF3F1414),
    success: Color(0xFF34D399), // emerald-400
    successSoft: Color(0xFF0B3B2E),
    warning: Color(0xFFFBBF24), // amber-400
    warningSoft: Color(0xFF422C06),
  );
}

/// Design tokens — the single source of truth for how anything looks.
///
/// Follows the shadcn/ui token model (background/foreground pairs, muted,
/// accent, destructive, border/input/ring) with the app's existing navy as
/// `primary`. Widgets never hardcode a Color/radius/size: they reference
/// these tokens, so changing a value here restyles the entire app.
///
/// Each field resolves against [PdsThemeController.instance.isDark] at read
/// time, so existing call sites (`PdsColors.foreground`) automatically track
/// the active light/dark mode without needing a BuildContext.
abstract final class PdsColors {
  static PdsPalette get _p =>
      PdsThemeController.instance.isDark ? PdsPalette.dark : PdsPalette.light;

  // Brand
  static Color get primary => _p.primary;
  static Color get primaryForeground => _p.primaryForeground;
  static Color get accent => _p.accent;
  static Color get accentSoft => _p.accentSoft;

  // Neutrals (shadcn zinc scale)
  static Color get background => _p.background;
  static Color get foreground => _p.foreground;
  static Color get card => _p.card;
  static Color get cardForeground => _p.cardForeground;
  static Color get secondary => _p.secondary;
  static Color get secondaryForeground => _p.secondaryForeground;
  static Color get muted => _p.muted;
  static Color get mutedForeground => _p.mutedForeground;

  // Lines & fields
  static Color get border => _p.border;
  static Color get input => _p.input;
  static Color get ring => _p.ring;

  // Status
  static Color get destructive => _p.destructive;
  static Color get destructiveForeground => _p.destructiveForeground;
  static Color get destructiveSoft => _p.destructiveSoft;
  static Color get success => _p.success;
  static Color get successSoft => _p.successSoft;
  static Color get warning => _p.warning;
  static Color get warningSoft => _p.warningSoft;
}

/// 4pt spacing scale. Use these instead of magic numbers.
abstract final class PdsSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;

  /// Default screen edge padding.
  static const EdgeInsets page = EdgeInsets.all(lg);
  static const EdgeInsets card = EdgeInsets.all(lg);
}

abstract final class PdsRadius {
  static const double sm = 6;
  static const double md = 10; // shadcn --radius (0.625rem)
  static const double lg = 14;
  static const double full = 999;

  static final BorderRadius smBr = BorderRadius.circular(sm);
  static final BorderRadius mdBr = BorderRadius.circular(md);
  static final BorderRadius lgBr = BorderRadius.circular(lg);
  static final BorderRadius pill = BorderRadius.circular(full);
}

/// shadcn typography scale mapped to Flutter TextStyles.
///
/// Getters (not `static const`) because the color they embed depends on the
/// active light/dark mode — see [PdsColors].
abstract final class PdsType {
  static TextStyle get h1 => TextStyle(
        fontSize: 30,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.5,
        color: PdsColors.foreground,
      );
  static TextStyle get h2 => TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
        color: PdsColors.foreground,
      );
  static TextStyle get h3 => TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: PdsColors.foreground,
      );
  static TextStyle get h4 => TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w600,
        color: PdsColors.foreground,
      );
  static TextStyle get body => TextStyle(fontSize: 15, color: PdsColors.foreground);
  static TextStyle get small => TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: PdsColors.foreground,
      );
  static TextStyle get muted =>
      TextStyle(fontSize: 13, color: PdsColors.mutedForeground);
  static TextStyle get label => TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: PdsColors.foreground,
      );

  /// Uppercase section eyebrow (drawer sections, list group headers).
  static TextStyle get overline => TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.1,
        color: PdsColors.mutedForeground,
      );
}
