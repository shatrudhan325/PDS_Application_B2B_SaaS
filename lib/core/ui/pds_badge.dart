import 'package:flutter/material.dart';

import '../theme/pds_tokens.dart';

enum PdsBadgeVariant { primary, secondary, outline, destructive, success, warning }

/// Small status pill (shadcn Badge): leave status, attendance status, role.
class PdsBadge extends StatelessWidget {
  const PdsBadge({
    super.key,
    required this.label,
    this.variant = PdsBadgeVariant.secondary,
  });

  final String label;
  final PdsBadgeVariant variant;

  /// Maps common backend status strings to a variant so every screen colors
  /// them the same way (PENDING → warning, APPROVED → success, ...).
  factory PdsBadge.status(String status, {Key? key}) {
    final s = status.toUpperCase();
    final variant = switch (s) {
      'APPROVED' || 'PRESENT' || 'ACTIVE' || 'LOGGED_IN' => PdsBadgeVariant.success,
      'PENDING' || 'NOT_TAGGED' || 'FIRST_LOGIN' => PdsBadgeVariant.warning,
      'REJECTED' || 'ABSENT' || 'BLOCKED' => PdsBadgeVariant.destructive,
      _ => PdsBadgeVariant.secondary,
    };
    return PdsBadge(key: key, label: status, variant: variant);
  }

  @override
  Widget build(BuildContext context) {
    final (bg, fg, side) = switch (variant) {
      PdsBadgeVariant.primary => (
          PdsColors.primary,
          PdsColors.primaryForeground,
          BorderSide.none
        ),
      PdsBadgeVariant.secondary => (
          PdsColors.secondary,
          PdsColors.secondaryForeground,
          BorderSide.none
        ),
      PdsBadgeVariant.outline => (
          Colors.transparent,
          PdsColors.foreground,
          const BorderSide(color: PdsColors.border)
        ),
      PdsBadgeVariant.destructive => (
          PdsColors.destructiveSoft,
          PdsColors.destructive,
          BorderSide.none
        ),
      PdsBadgeVariant.success => (
          PdsColors.successSoft,
          PdsColors.success,
          BorderSide.none
        ),
      PdsBadgeVariant.warning => (
          PdsColors.warningSoft,
          PdsColors.warning,
          BorderSide.none
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: PdsSpacing.sm + 2,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: PdsRadius.pill,
        border: side == BorderSide.none ? null : Border.fromBorderSide(side),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: fg),
      ),
    );
  }
}
