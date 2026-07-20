import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get/get.dart';

import 'package:pds_app/core/ui/ui.dart';
import 'package:pds_app/features/attendance/bloc/dashboard_stats_cubit.dart';
import 'package:pds_app/features/attendance/presentation/attendance_history_page.dart';
import 'package:pds_app/features/leave/presentation/my_leaves_page.dart';

/// Overview row — total attendance (local sqflite count, see
/// DashboardStatsCubit for a note on why it's currently always 0) and a
/// static "Leave" tile linking to My Leaves.
class OverviewRow extends StatelessWidget {
  const OverviewRow({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => DashboardStatsCubit(),
      child: Row(
        children: [
          Expanded(
            child: BlocBuilder<DashboardStatsCubit, int>(
              builder: (context, count) => _OverviewCard(
                title: 'Total Attendance',
                count: '-',
                icon: Icons.trending_up,
                iconBg: PdsColors.accentSoft,
                iconColor: PdsColors.accent,
                onTap: () => Get.to(() => const AttendanceHistoryPage()),
              ),
            ),
          ),
          const SizedBox(width: PdsSpacing.md),
          Expanded(
            child: _OverviewCard(
              title: 'Leave',
              count: '-',
              icon: Icons.event_note_outlined,
              iconBg: PdsColors.warningSoft,
              iconColor: PdsColors.warning,
              onTap: () => Get.to(() => const MyLeavesPage()),
            ),
          ),
        ],
      ),
    );
  }
}

class _OverviewCard extends StatelessWidget {
  const _OverviewCard({
    required this.title,
    required this.count,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    this.onTap,
  });

  final String title;
  final String count;
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return PdsCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(PdsSpacing.sm),
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: PdsRadius.mdBr,
            ),
            child: Icon(icon, size: 22, color: iconColor),
          ),
          const SizedBox(height: PdsSpacing.md),
          Text(title, style: PdsType.muted),
          const SizedBox(height: PdsSpacing.xs),
          Text(
            count,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: PdsColors.foreground,
            ),
          ),
        ],
      ),
    );
  }
}
