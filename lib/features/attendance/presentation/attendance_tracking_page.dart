import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:pds_app/core/network/api_client.dart';
import 'package:pds_app/core/ui/ui.dart';
import 'package:pds_app/features/Location_Get&Finde_Mock/attandenceLocation.dart';
import 'package:pds_app/features/permissions/cubit/permissions_cubit.dart';
import 'package:pds_app/features/permissions/models/permission_profile.dart';
import 'package:pds_app/features/permissions/widgets/permission_gate.dart';

import '../bloc/attendance_tracking_cubit.dart';
import '../data/attendance_repository.dart';
import '../models/attendance_location_data.dart';
import '../models/attendance_record.dart';

/// Daily check-in / check-out — migrated from the legacy GetX screen.
/// Live GPS via LiveLocationWidgets, a 1-second elapsed timer, and the
/// check-out confirmation dialog are all preserved.
class AttendanceTrackingPage extends StatelessWidget {
  const AttendanceTrackingPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (ctx) =>
          AttendanceTrackingCubit(AttendanceRepository(ctx.read<ApiClient>())),
      child: const _TrackingView(),
    );
  }
}

class _TrackingView extends StatefulWidget {
  const _TrackingView();

  @override
  State<_TrackingView> createState() => _TrackingViewState();
}

class _TrackingViewState extends State<_TrackingView> {
  AttendanceLocationData? _lastLocation;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    // Refresh the elapsed-time display each second while checked in.
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _confirmCheckOut(BuildContext context) async {
    final cubit = context.read<AttendanceTrackingCubit>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (dctx) => AlertDialog(
        title: const Text('Confirm check out'),
        content: const Text('Are you sure you want to check out?'),
        actions: [
          PdsButton(
            label: 'No',
            variant: PdsButtonVariant.ghost,
            onPressed: () => Navigator.of(dctx).pop(false),
          ),
          PdsButton(
            label: 'Yes',
            variant: PdsButtonVariant.destructive,
            onPressed: () => Navigator.of(dctx).pop(true),
          ),
        ],
      ),
    );
    if (ok == true) cubit.checkOut(_lastLocation);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Daily Attendance')),
      body: BlocConsumer<AttendanceTrackingCubit, AttendanceTrackingState>(
        listenWhen: (prev, next) =>
            next.notice != null && next.noticeSeq != prev.noticeSeq,
        listener: (context, state) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(
              content: Text(state.notice!),
              backgroundColor: PdsColors.destructive,
            ));
        },
        builder: (context, state) {
          final record = state.record;
          // Pull-to-refresh: refetches the permission profile (so a grant
          // flipped server-side unlocks the button without re-login) and
          // today's attendance record.
          return RefreshIndicator(
            onRefresh: () => Future.wait([
              context.read<PermissionsCubit>().load(force: true),
              context.read<AttendanceTrackingCubit>().fetchToday(),
            ]),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: PdsSpacing.page,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _locationCard(),
                  const SizedBox(height: PdsSpacing.lg),
                  _actionCard(context, state),
                  const SizedBox(height: PdsSpacing.xl),
                  const PdsSectionLabel("Today's Log"),
                  const SizedBox(height: PdsSpacing.sm),
                  _logCard(record),
                  const SizedBox(height: PdsSpacing.lg),
                  Center(
                    child: PdsButton(
                      label: 'View Past Records',
                      variant: PdsButtonVariant.link,
                      onPressed: () =>
                          context.push('/attendance/history'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  /// Live GPS card. LiveLocationWidgets renders white text, so it sits on
  /// the brand-navy surface.
  Widget _locationCard() {
    return Container(
      decoration: BoxDecoration(
        color: PdsColors.primary,
        borderRadius: PdsRadius.lgBr,
      ),
      padding: const EdgeInsets.all(PdsSpacing.xs),
      child: SizedBox(
        height: 200,
        child: LiveLocationWidgets(
          onLocationUpdate: (loc) => _lastLocation = loc,
        ),
      ),
    );
  }

  Widget _actionCard(BuildContext context, AttendanceTrackingState state) {
    final record = state.record;
    final isCheckedIn = record.isCheckedIn;
    return PdsCard(
      color: PdsColors.primary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(isCheckedIn ? Icons.work_history : Icons.timer_outlined,
                  color: Colors.white, size: 22),
              const SizedBox(width: PdsSpacing.sm),
              Expanded(
                child: Text(
                  isCheckedIn ? 'Work in progress' : 'Ready to start',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 17,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: PdsSpacing.sm),
          Text(
            isCheckedIn
                ? 'Checked in at ${AttendanceRecord.formatTime(record.checkInTime)}'
                : 'Tap the button to log your attendance.',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.9)),
          ),
          const SizedBox(height: PdsSpacing.lg),
          // Marking attendance needs ATTENDANCE.create from my-permissions;
          // read-only roles see the button greyed out with an explanation.
          PermissionBuilder(
            builder: (context, profile) {
              final canMark =
                  profile?.can(PermObject.attendance, PermAction.create) ??
                      false;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  IgnorePointer(
                    ignoring: !canMark,
                    child: Opacity(
                      opacity: canMark ? 1 : 0.4,
                      child: _CheckButton(
                        isCheckedIn: isCheckedIn,
                        sending: state.sending,
                        onCheckIn: () => context
                            .read<AttendanceTrackingCubit>()
                            .checkIn(_lastLocation),
                        onCheckOut: () => _confirmCheckOut(context),
                      ),
                    ),
                  ),
                  if (!canMark) ...[
                    const SizedBox(height: PdsSpacing.sm),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.lock_outline,
                            size: 14,
                            color: Colors.white.withValues(alpha: 0.8)),
                        const SizedBox(width: PdsSpacing.xs),
                        Text(
                          "You don't have permission to mark attendance",
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.8),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _logCard(AttendanceRecord record) {
    final hasIn = record.checkInTime != null;
    final hasOut = record.checkOutTime != null;
    final ongoing = record.isCheckedIn;
    return PdsCard(
      child: Column(
        children: [
          _logRow(
            icon: hasIn ? Icons.check_circle : Icons.access_time,
            iconColor: hasIn ? PdsColors.success : PdsColors.mutedForeground,
            iconBg: hasIn ? PdsColors.successSoft : PdsColors.muted,
            label: 'Check-in',
            value: AttendanceRecord.formatTime(record.checkInTime),
            badge: hasIn ? 'Logged' : null,
            badgeVariant: PdsBadgeVariant.success,
          ),
          const Divider(height: PdsSpacing.xl),
          _logRow(
            icon: hasOut ? Icons.cancel : Icons.access_time,
            iconColor: hasOut
                ? PdsColors.destructive
                : (ongoing ? PdsColors.warning : PdsColors.mutedForeground),
            iconBg: hasOut ? PdsColors.destructiveSoft : PdsColors.muted,
            label: 'Check-out',
            value: hasOut
                ? AttendanceRecord.formatTime(record.checkOutTime)
                : (ongoing ? 'Ongoing…' : '—'),
            badge: hasOut ? 'Logged' : null,
            badgeVariant: PdsBadgeVariant.destructive,
          ),
          const Divider(height: PdsSpacing.xl),
          _logRow(
            icon: Icons.access_time,
            iconColor: PdsColors.accent,
            iconBg: PdsColors.accentSoft,
            label: 'Total hours',
            value: record.elapsedTime,
          ),
        ],
      ),
    );
  }

  Widget _logRow({
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String label,
    required String value,
    String? badge,
    PdsBadgeVariant badgeVariant = PdsBadgeVariant.secondary,
  }) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(color: iconBg, borderRadius: PdsRadius.mdBr),
          child: Icon(icon, color: iconColor, size: 20),
        ),
        const SizedBox(width: PdsSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: PdsType.muted),
              const SizedBox(height: 2),
              Text(value, style: PdsType.small),
            ],
          ),
        ),
        if (badge != null) PdsBadge(label: badge, variant: badgeVariant),
      ],
    );
  }
}

class _CheckButton extends StatelessWidget {
  const _CheckButton({
    required this.isCheckedIn,
    required this.sending,
    required this.onCheckIn,
    required this.onCheckOut,
  });

  final bool isCheckedIn;
  final bool sending;
  final VoidCallback onCheckIn;
  final VoidCallback onCheckOut;

  @override
  Widget build(BuildContext context) {
    // White-on-navy for check-in, red for check-out — matches the legacy
    // colour language while sitting on the navy action card.
    final bg = isCheckedIn ? PdsColors.destructive : Colors.white;
    final fg = isCheckedIn ? Colors.white : PdsColors.primary;
    return Opacity(
      opacity: sending ? 0.7 : 1,
      child: Material(
        color: bg,
        borderRadius: PdsRadius.mdBr,
        child: InkWell(
          onTap: sending ? null : (isCheckedIn ? onCheckOut : onCheckIn),
          borderRadius: PdsRadius.mdBr,
          child: SizedBox(
            height: 50,
            child: Center(
              child: sending
                  ? SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: PdsColors.primary),
                    )
                  : Text(
                      isCheckedIn ? 'CHECK OUT' : 'CHECK IN',
                      style: TextStyle(
                        color: fg,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        letterSpacing: 0.5,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
