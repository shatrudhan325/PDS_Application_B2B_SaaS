import 'package:flutter/material.dart';

import '../theme/pds_tokens.dart';

/// shadcn button variants. [outlineDestructive] is the bordered red
/// secondary-danger action (e.g. Reject next to a primary Approve).
enum PdsButtonVariant {
  primary,
  secondary,
  outline,
  outlineDestructive,
  ghost,
  destructive,
  link,
}

enum PdsButtonSize { sm, md, lg }

/// The one button for the whole app.
///
/// ```dart
/// PdsButton(label: 'Sign In', onPressed: _submit, loading: isLoading)
/// PdsButton(label: 'Reject', variant: PdsButtonVariant.destructive, ...)
/// PdsButton(label: 'Cancel', variant: PdsButtonVariant.ghost, ...)
/// ```
class PdsButton extends StatelessWidget {
  const PdsButton({
    super.key,
    required this.label,
    this.onPressed,
    this.variant = PdsButtonVariant.primary,
    this.size = PdsButtonSize.md,
    this.icon,
    this.loading = false,
    this.expand = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final PdsButtonVariant variant;
  final PdsButtonSize size;
  final IconData? icon;

  /// Shows a spinner and disables the button — the standard async-tap state.
  final bool loading;

  /// Stretch to the parent's full width (form submit buttons).
  final bool expand;

  double get _height => switch (size) {
        PdsButtonSize.sm => 36,
        PdsButtonSize.md => 44,
        PdsButtonSize.lg => 52,
      };

  double get _fontSize => switch (size) {
        PdsButtonSize.sm => 13,
        PdsButtonSize.md => 15,
        PdsButtonSize.lg => 16,
      };

  @override
  Widget build(BuildContext context) {
    final (bg, fg, side) = switch (variant) {
      PdsButtonVariant.primary => (
          PdsColors.primary,
          PdsColors.primaryForeground,
          BorderSide.none
        ),
      PdsButtonVariant.secondary => (
          PdsColors.secondary,
          PdsColors.secondaryForeground,
          BorderSide.none
        ),
      PdsButtonVariant.outline => (
          Colors.transparent,
          PdsColors.foreground,
          const BorderSide(color: PdsColors.border)
        ),
      PdsButtonVariant.outlineDestructive => (
          Colors.transparent,
          PdsColors.destructive,
          const BorderSide(color: PdsColors.destructive)
        ),
      PdsButtonVariant.ghost => (
          Colors.transparent,
          PdsColors.foreground,
          BorderSide.none
        ),
      PdsButtonVariant.destructive => (
          PdsColors.destructive,
          Colors.white,
          BorderSide.none
        ),
      PdsButtonVariant.link => (
          Colors.transparent,
          PdsColors.accent,
          BorderSide.none
        ),
    };

    final disabled = onPressed == null || loading;

    final child = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (loading) ...[
          SizedBox(
            height: _fontSize + 2,
            width: _fontSize + 2,
            child: CircularProgressIndicator(strokeWidth: 2, color: fg),
          ),
          const SizedBox(width: PdsSpacing.sm),
        ] else if (icon != null) ...[
          Icon(icon, size: _fontSize + 3, color: fg),
          const SizedBox(width: PdsSpacing.sm),
        ],
        Text(
          label,
          style: TextStyle(
            fontSize: _fontSize,
            fontWeight: FontWeight.w600,
            color: fg,
            decoration: variant == PdsButtonVariant.link
                ? TextDecoration.underline
                : null,
            decorationColor: fg,
          ),
        ),
      ],
    );

    return Opacity(
      opacity: disabled ? 0.55 : 1,
      child: Material(
        color: bg,
        borderRadius: PdsRadius.mdBr,
        child: InkWell(
          onTap: disabled ? null : onPressed,
          borderRadius: PdsRadius.mdBr,
          child: Container(
            height: _height,
            padding: EdgeInsets.symmetric(
              horizontal: size == PdsButtonSize.sm
                  ? PdsSpacing.md
                  : PdsSpacing.lg,
            ),
            decoration: BoxDecoration(
              borderRadius: PdsRadius.mdBr,
              border: side == BorderSide.none ? null : Border.fromBorderSide(side),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Square icon-only button (toolbars, list rows).
class PdsIconButton extends StatelessWidget {
  const PdsIconButton({
    super.key,
    required this.icon,
    this.onPressed,
    this.variant = PdsButtonVariant.ghost,
    this.tooltip,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final PdsButtonVariant variant;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (variant) {
      PdsButtonVariant.primary => (PdsColors.primary, PdsColors.primaryForeground),
      PdsButtonVariant.secondary => (PdsColors.secondary, PdsColors.secondaryForeground),
      PdsButtonVariant.destructive => (PdsColors.destructiveSoft, PdsColors.destructive),
      _ => (Colors.transparent, PdsColors.mutedForeground),
    };

    final button = Material(
      color: bg,
      borderRadius: PdsRadius.mdBr,
      child: InkWell(
        onTap: onPressed,
        borderRadius: PdsRadius.mdBr,
        child: SizedBox(
          height: 40,
          width: 40,
          child: Icon(icon, size: 20, color: fg),
        ),
      ),
    );
    return tooltip == null ? button : Tooltip(message: tooltip!, child: button);
  }
}
