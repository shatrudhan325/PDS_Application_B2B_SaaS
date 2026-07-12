import 'package:flutter/material.dart';

/// Design tokens — the single source of truth for how anything looks.
///
/// Follows the shadcn/ui token model (background/foreground pairs, muted,
/// accent, destructive, border/input/ring) with the app's existing navy as
/// `primary`. Widgets never hardcode a Color/radius/size: they reference
/// these tokens, so changing a value here restyles the entire app.
abstract final class PdsColors {
  // Brand
  static const primary = Color(0xFF003060); // PDS navy
  static const primaryForeground = Color(0xFFF8FAFC);
  static const accent = Color(0xFF1A57D8); // action blue
  static const accentSoft = Color(0xFFE8F1FF);

  // Neutrals (shadcn zinc scale)
  static const background = Color(0xFFFAFAFA); // zinc-50 scaffold
  static const foreground = Color(0xFF09090B); // zinc-950 text
  static const card = Color(0xFFFFFFFF);
  static const cardForeground = Color(0xFF09090B);
  static const secondary = Color(0xFFF4F4F5); // zinc-100
  static const secondaryForeground = Color(0xFF18181B); // zinc-900
  static const muted = Color(0xFFF4F4F5);
  static const mutedForeground = Color(0xFF71717A); // zinc-500

  // Lines & fields
  static const border = Color(0xFFE4E4E7); // zinc-200
  static const input = Color(0xFFE4E4E7);
  static const ring = accent;

  // Status
  static const destructive = Color(0xFFDC2626); // red-600
  static const destructiveForeground = Color(0xFFFEF2F2);
  static const destructiveSoft = Color(0xFFFEE2E2);
  static const success = Color(0xFF059669); // emerald-600
  static const successSoft = Color(0xFFD1FAE5);
  static const warning = Color(0xFFD97706); // amber-600
  static const warningSoft = Color(0xFFFEF3C7);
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
abstract final class PdsType {
  static const h1 = TextStyle(
    fontSize: 30,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.5,
    color: PdsColors.foreground,
  );
  static const h2 = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.3,
    color: PdsColors.foreground,
  );
  static const h3 = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w600,
    color: PdsColors.foreground,
  );
  static const h4 = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w600,
    color: PdsColors.foreground,
  );
  static const body = TextStyle(fontSize: 15, color: PdsColors.foreground);
  static const small = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w500,
    color: PdsColors.foreground,
  );
  static const muted = TextStyle(fontSize: 13, color: PdsColors.mutedForeground);
  static const label = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    color: PdsColors.foreground,
  );

  /// Uppercase section eyebrow (drawer sections, list group headers).
  static const overline = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w700,
    letterSpacing: 1.1,
    color: PdsColors.mutedForeground,
  );
}
