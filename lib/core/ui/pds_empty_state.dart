import 'package:flutter/material.dart';

import '../theme/pds_tokens.dart';
import 'pds_button.dart';

/// Centered empty/error/forbidden state: icon in a muted circle, title,
/// message, optional actions. One shape for every "nothing here" screen.
class PdsEmptyState extends StatelessWidget {
  const PdsEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.primaryAction,
    this.secondaryAction,
    this.iconColor = PdsColors.mutedForeground,
  });

  final IconData icon;
  final String title;
  final String? message;
  final PdsButton? primaryAction;
  final PdsButton? secondaryAction;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(PdsSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 72,
              width: 72,
              decoration: const BoxDecoration(
                color: PdsColors.muted,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 34, color: iconColor),
            ),
            const SizedBox(height: PdsSpacing.lg),
            Text(title, style: PdsType.h3, textAlign: TextAlign.center),
            if (message != null) ...[
              const SizedBox(height: PdsSpacing.sm),
              Text(
                message!,
                style: PdsType.muted,
                textAlign: TextAlign.center,
              ),
            ],
            if (primaryAction != null || secondaryAction != null) ...[
              const SizedBox(height: PdsSpacing.xl),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (secondaryAction != null) ...[
                    secondaryAction!,
                    const SizedBox(width: PdsSpacing.md),
                  ],
                  if (primaryAction != null) primaryAction!,
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
