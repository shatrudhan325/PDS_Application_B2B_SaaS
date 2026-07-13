import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:pds_app/app/router/route_paths.dart';
import 'package:pds_app/core/ui/ui.dart';

/// Quick Actions — Check In/Out, Attendance History, Map view.
class QuickActionsCard extends StatelessWidget {
  const QuickActionsCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _tile(
          context,
          iconBg: PdsColors.accentSoft,
          iconColor: PdsColors.accent,
          icon: Icons.login,
          title: 'Check In / Out',
          subtitle: 'Open attendance screen',
          onTap: () => context.push(RoutePaths.attendance),
        ),
        const SizedBox(height: PdsSpacing.md),
        _tile(
          context,
          iconBg: PdsColors.warningSoft,
          iconColor: PdsColors.warning,
          icon: Icons.history,
          title: 'Attendance History',
          subtitle: 'View past records',
          onTap: () => context.push(RoutePaths.attendanceHistory),
        ),
        const SizedBox(height: PdsSpacing.md),
        _tile(
          context,
          iconBg: PdsColors.accentSoft,
          iconColor: PdsColors.accent,
          icon: Icons.map_outlined,
          title: 'View My Sites',
          subtitle: 'Open map view',
          onTap: () => context.push(RoutePaths.map),
        ),
      ],
    );
  }

  Widget _tile(
    BuildContext context, {
    required Color iconBg,
    required Color iconColor,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return PdsCard(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: iconBg, borderRadius: PdsRadius.mdBr),
            child: Icon(icon, color: iconColor, size: 22),
          ),
          const SizedBox(width: PdsSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: PdsType.h4.copyWith(fontSize: 15)),
                const SizedBox(height: PdsSpacing.xs),
                Text(subtitle, style: PdsType.muted),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded,
              size: 22, color: PdsColors.mutedForeground),
        ],
      ),
    );
  }
}
