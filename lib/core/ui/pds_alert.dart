import 'package:flutter/material.dart';

import '../theme/pds_tokens.dart';
import 'pds_button.dart';

enum PdsAlertVariant { info, success, warning, destructive }

/// Inline alert banner (shadcn Alert): degraded-permissions notice,
/// offline notice, validation summaries. Optional action button.
class PdsAlert extends StatelessWidget {
  const PdsAlert({
    super.key,
    required this.message,
    this.title,
    this.variant = PdsAlertVariant.info,
    this.actionLabel,
    this.onAction,
  });

  final String message;
  final String? title;
  final PdsAlertVariant variant;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, icon) = switch (variant) {
      PdsAlertVariant.info => (
          PdsColors.accentSoft,
          PdsColors.accent,
          Icons.info_outline
        ),
      PdsAlertVariant.success => (
          PdsColors.successSoft,
          PdsColors.success,
          Icons.check_circle_outline
        ),
      PdsAlertVariant.warning => (
          PdsColors.warningSoft,
          PdsColors.warning,
          Icons.warning_amber_outlined
        ),
      PdsAlertVariant.destructive => (
          PdsColors.destructiveSoft,
          PdsColors.destructive,
          Icons.error_outline
        ),
    };

    return Container(
      padding: const EdgeInsets.all(PdsSpacing.md),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: PdsRadius.mdBr,
        border: Border.all(color: fg.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: fg),
          const SizedBox(width: PdsSpacing.sm + 2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null) ...[
                  Text(
                    title!,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: fg,
                    ),
                  ),
                  const SizedBox(height: 2),
                ],
                Text(
                  message,
                  style: TextStyle(fontSize: 13, color: PdsColors.foreground.withValues(alpha: 0.85)),
                ),
              ],
            ),
          ),
          if (actionLabel != null) ...[
            const SizedBox(width: PdsSpacing.sm),
            PdsButton(
              label: actionLabel!,
              size: PdsButtonSize.sm,
              variant: PdsButtonVariant.ghost,
              onPressed: onAction,
            ),
          ],
        ],
      ),
    );
  }
}
