import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:pds_app/Widgets/Attandence/Attandence_Page/Attandence_Controller.dart';
import 'package:pds_app/app/router/route_paths.dart';

class QuickActions extends StatelessWidget {
  final double scale;
  final double Function(double) sp;
  final AttendanceController attendanceController;

  const QuickActions({
    super.key,
    required this.scale,
    required this.sp,
    required this.attendanceController,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _quickCard(
          scale: scale,
          sp: sp,
          bgColor: Colors.white,
          iconBg: const Color(0xFFE8F1FF),
          iconColor: const Color(0xFF1A57D8),
          icon: Icons.login,
          title: 'Check In / Out',
          subtitle: 'Open attendance screen',
          onTap: () => context.push(RoutePaths.attendance),
        ),
        SizedBox(height: 12 * scale),
        _quickCard(
          scale: scale,
          sp: sp,
          bgColor: const Color(0xFFFFF4DD),
          iconBg: const Color(0xFFFFE5BA),
          iconColor: const Color(0xFFFF9400),
          icon: Icons.history,
          title: 'Attendance History',
          subtitle: 'View past records',
          onTap: () => context.push(RoutePaths.attendanceHistory),
        ),
        SizedBox(height: 12 * scale),
        _quickCard(
          scale: scale,
          sp: sp,
          bgColor: Colors.white,
          iconBg: const Color(0xFFE8F1FF),
          iconColor: const Color(0xFF1A57D8),
          icon: Icons.map_outlined,
          title: 'View My Sites',
          subtitle: 'Open map view',
          onTap: () => context.push(RoutePaths.map),
        ),
      ],
    );
  }

  Widget _quickCard({
    required double scale,
    required double Function(double) sp,
    required Color bgColor,
    required Color iconBg,
    required Color iconColor,
    required IconData icon,
    required String title,
    required String subtitle,
    VoidCallback? onTap,
  }) {
    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(18 * scale),
      elevation: 0,
      child: InkWell(
        borderRadius: BorderRadius.circular(18 * scale),
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.all(16 * scale),
          child: Row(
            children: [
              Container(
                width: 40 * scale,
                height: 40 * scale,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(14 * scale),
                ),
                child: Icon(icon, color: iconColor, size: 22 * scale),
              ),
              SizedBox(width: 16 * scale),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: sp(15),
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF111827),
                      ),
                    ),
                    SizedBox(height: 4 * scale),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: sp(12),
                        color: const Color(0xFF6B7280),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 22 * scale,
                color: Colors.grey.shade400,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
