import 'package:flutter/material.dart';

import 'package:pds_app/core/ui/ui.dart';

/// Today's Summary — static placeholder content, unchanged from the legacy
/// widget (no backing data source existed there either).
class TodaySummaryCard extends StatelessWidget {
  const TodaySummaryCard({super.key});

  @override
  Widget build(BuildContext context) {
    return PdsCard(
      child: Column(
        children: [
          _row(
            bg: PdsColors.successSoft,
            iconColor: PdsColors.success,
            icon: Icons.check_circle_outline,
            text: '2 site visits planned',
          ),
          const SizedBox(height: PdsSpacing.sm),
          _row(
            bg: PdsColors.destructiveSoft,
            iconColor: PdsColors.destructive,
            icon: Icons.error_outline,
            text: '1 urgent issue pending',
          ),
          const SizedBox(height: PdsSpacing.sm),
          _row(
            bg: PdsColors.accentSoft,
            iconColor: PdsColors.accent,
            icon: Icons.list_alt_outlined,
            text: '4 tickets under review',
          ),
        ],
      ),
    );
  }

  Widget _row({
    required Color bg,
    required Color iconColor,
    required IconData icon,
    required String text,
  }) {
    return Container(
      decoration: BoxDecoration(color: bg, borderRadius: PdsRadius.mdBr),
      padding: const EdgeInsets.symmetric(
        horizontal: PdsSpacing.md,
        vertical: PdsSpacing.sm + 2,
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: PdsColors.card,
              borderRadius: PdsRadius.smBr,
            ),
            child: Icon(icon, size: 20, color: iconColor),
          ),
          const SizedBox(width: PdsSpacing.md),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: iconColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
