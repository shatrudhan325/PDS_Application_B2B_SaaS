import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:pds_app/Widgets/Attandence/Attandence_History/AttandencePastRecord.dart';
import 'package:pds_app/Widgets/Leave_Screen&Login/Leave_Status.dart';

class OverviewRow extends StatelessWidget {
  final double scale;
  final double Function(double) sp;
  final int totalAttendance;

  const OverviewRow({
    super.key,
    required this.scale,
    required this.sp,
    required this.totalAttendance,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _OverviewCard(
            scale: scale,
            sp: sp,
            title: 'Total Attandence',
            count: totalAttendance.toString(),
            icon: Icons.trending_up,
            bgColor: Colors.white,
            iconBg: const Color(0xFFE7F0FF),
            iconColor: const Color(0xFF3677F6),
            onTap: () => Get.to(() => const PastRecordsScreen()),
          ),
        ),
        SizedBox(width: 12 * scale),
        Expanded(
          child: _OverviewCard(
            scale: scale,
            sp: sp,
            title: 'Leave',
            count: "-",
            icon: Icons.leave_bags_at_home,
            bgColor: const Color(0xFFFFF4DD),
            iconBg: const Color(0xFFFFE6BA),
            iconColor: const Color(0xFFFF9400),
            onTap: () => Get.to(() => const MyLeavesScreen()),
          ),
        ),
      ],
    );
  }
}

class _OverviewCard extends StatelessWidget {
  final double scale;
  final double Function(double) sp;
  final String title;
  final String count;
  final IconData icon;
  final Color bgColor;
  final Color iconBg;
  final Color iconColor;
  final VoidCallback? onTap;

  const _OverviewCard({
    required this.scale,
    required this.sp,
    required this.title,
    required this.count,
    required this.icon,
    required this.bgColor,
    required this.iconBg,
    required this.iconColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(18 * scale),
      elevation: 0,
      child: InkWell(
        borderRadius: BorderRadius.circular(18 * scale),
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.all(16 * scale),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: EdgeInsets.all(8 * scale),
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(12 * scale),
                ),
                child: Icon(icon, size: 22 * scale, color: iconColor),
              ),
              SizedBox(height: 12 * scale),
              Text(
                title,
                style: TextStyle(
                  fontSize: sp(13),
                  color: const Color(0xFF6B7280),
                ),
              ),
              SizedBox(height: 4 * scale),
              Text(
                count,
                style: TextStyle(
                  fontSize: sp(22),
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF111827),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
