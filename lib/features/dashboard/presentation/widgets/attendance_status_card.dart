import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import 'package:pds_app/core/network/api_client.dart';
import 'package:pds_app/core/ui/ui.dart';
import 'package:pds_app/features/attendance/bloc/attendance_tracking_cubit.dart';
import 'package:pds_app/features/attendance/data/attendance_repository.dart';
import 'package:pds_app/features/attendance/models/attendance_record.dart';
import 'package:pds_app/features/attendance/presentation/attendance_tracking_page.dart';

/// "My Attendance" card — migrated from the legacy dashboard AttendanceCard,
/// now backed by the same AttendanceTrackingCubit the Tracking page uses
/// (GET /v1/m/attendance/today) instead of the retired GetX controller.
class AttendanceStatusCard extends StatelessWidget {
  const AttendanceStatusCard({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (ctx) =>
          AttendanceTrackingCubit(AttendanceRepository(ctx.read<ApiClient>())),
      child: const _StatusCardView(),
    );
  }
}

class _StatusCardView extends StatefulWidget {
  const _StatusCardView();

  @override
  State<_StatusCardView> createState() => _StatusCardViewState();
}

class _StatusCardViewState extends State<_StatusCardView> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    // Re-render each second while checked in so the elapsed time is live,
    // matching the legacy per-second controller timer.
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AttendanceTrackingCubit, AttendanceTrackingState>(
      builder: (context, state) {
        final record = state.record;
        final isCheckedIn = record.isCheckedIn;
        final hasCheckedOut = record.checkOutTime != null;

        final String mainStatus;
        final String subStatus;
        final Color statusColor;
        if (isCheckedIn) {
          mainStatus = 'Checked In';
          subStatus =
              'Since ${AttendanceRecord.formatTime(record.checkInTime)} • ${record.elapsedTime}';
          statusColor = PdsColors.success;
        } else if (hasCheckedOut) {
          mainStatus = 'Checked Out';
          subStatus = 'At ${AttendanceRecord.formatTime(record.checkOutTime)}';
          statusColor = PdsColors.warning;
        } else {
          mainStatus = 'Attendance Not Marked';
          subStatus = 'Tap Check In to mark your attendance';
          statusColor = PdsColors.destructive;
        }

        return PdsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: PdsColors.muted,
                      borderRadius: PdsRadius.mdBr,
                    ),
                    child: const Icon(Icons.access_time,
                        color: PdsColors.mutedForeground, size: 22),
                  ),
                  const SizedBox(width: PdsSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Current Time • ${DateFormat.jm().format(DateTime.now())}',
                          style: PdsType.muted.copyWith(fontSize: 11),
                        ),
                        const SizedBox(height: 2),
                        Text(mainStatus, style: PdsType.h4),
                        const SizedBox(height: PdsSpacing.xs),
                        Text(subStatus, style: PdsType.muted.copyWith(fontSize: 11)),
                      ],
                    ),
                  ),
                  Text(
                    isCheckedIn
                        ? 'Active'
                        : (hasCheckedOut ? 'Completed' : 'Inactive'),
                    style: TextStyle(
                      fontSize: 12,
                      color: statusColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: PdsSpacing.lg),
              PdsButton(
                label: isCheckedIn ? 'View Details' : 'Check In',
                icon: isCheckedIn ? Icons.visibility_rounded : Icons.login_rounded,
                expand: true,
                onPressed: () => Get.to(() => const AttendanceTrackingPage()),
              ),
            ],
          ),
        );
      },
    );
  }
}
