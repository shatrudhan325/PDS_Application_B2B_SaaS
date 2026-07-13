import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:syncfusion_flutter_calendar/calendar.dart';

import 'package:pds_app/core/network/api_client.dart';
import 'package:pds_app/core/ui/ui.dart';

import '../bloc/attendance_history_cubit.dart';
import '../data/attendance_repository.dart';
import '../models/attendance_day.dart';

/// Attendance history calendar — migrated from the legacy raw-http screen.
/// Backend-driven (current + previous month), coloured cells, tap a day to
/// see its records. The 3-month rolling window and future-day exclusion are
/// preserved.
class AttendanceHistoryPage extends StatelessWidget {
  const AttendanceHistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (ctx) =>
          AttendanceHistoryCubit(AttendanceRepository(ctx.read<ApiClient>())),
      child: const _HistoryView(),
    );
  }
}

class _HistoryView extends StatefulWidget {
  const _HistoryView();

  @override
  State<_HistoryView> createState() => _HistoryViewState();
}

class _HistoryViewState extends State<_HistoryView> {
  DateTime? _selectedDay;

  final DateTime _today = DateTime.now();
  late final DateTime _firstAllowedDay = DateTime(_today.year, _today.month, 1)
      .subtract(const Duration(days: 31));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Attendance History')),
      body: BlocBuilder<AttendanceHistoryCubit, AttendanceHistoryState>(
        builder: (context, state) {
          if (state.status == HistoryStatus.loading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.status == HistoryStatus.failure) {
            return PdsEmptyState(
              icon: Icons.event_busy_outlined,
              title: 'Could not load history',
              message: "We couldn't load your attendance records.",
              primaryAction: PdsButton(
                label: 'Retry',
                variant: PdsButtonVariant.outline,
                onPressed: () => context.read<AttendanceHistoryCubit>().load(),
              ),
            );
          }
          return Column(
            children: [
              _calendar(context, state),
              Expanded(child: _selectedDayRecords(state)),
            ],
          );
        },
      ),
    );
  }

  Widget _calendar(BuildContext context, AttendanceHistoryState state) {
    return Container(
      margin: const EdgeInsets.all(PdsSpacing.md),
      height: 380,
      decoration: BoxDecoration(
        color: PdsColors.card,
        borderRadius: PdsRadius.lgBr,
        border: Border.all(color: PdsColors.border),
      ),
      child: SfCalendar(
        view: CalendarView.month,
        minDate: _firstAllowedDay,
        maxDate: _today,
        headerStyle: const CalendarHeaderStyle(
          textStyle: PdsType.h4,
        ),
        monthViewSettings: const MonthViewSettings(
          showTrailingAndLeadingDates: false,
          appointmentDisplayMode: MonthAppointmentDisplayMode.none,
        ),
        monthCellBuilder: (context, details) {
          final records = state.forDay(details.date);
          final isToday = _isSameDay(details.date, _today);
          final bg = _cellColor(details.date, records);
          final status = records.isEmpty ? null : records.first.status;

          return Container(
            margin: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: PdsRadius.smBr,
              border: isToday
                  ? Border.all(color: PdsColors.accent, width: 2)
                  : null,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${details.date.day}',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                    color: isToday ? PdsColors.accent : PdsColors.foreground,
                  ),
                ),
                if (status != null) ...[
                  const SizedBox(height: 3),
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: _statusColor(status),
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ],
            ),
          );
        },
        onTap: (details) {
          if (details.date != null &&
              details.targetElement == CalendarElement.calendarCell) {
            setState(() => _selectedDay = details.date);
          }
        },
      ),
    );
  }

  Widget _selectedDayRecords(AttendanceHistoryState state) {
    if (_selectedDay == null) {
      return const Center(child: Text('Select a date', style: PdsType.muted));
    }
    final records = state.forDay(_selectedDay!);
    if (records.isEmpty) {
      return const Center(
        child: Text('No attendance for this day', style: PdsType.muted),
      );
    }
    return ListView.separated(
      padding: PdsSpacing.page,
      itemCount: records.length,
      separatorBuilder: (_, _) => const SizedBox(height: PdsSpacing.md),
      itemBuilder: (context, i) => _dayCard(records[i]),
    );
  }

  Widget _dayCard(AttendanceDay r) {
    return PdsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(_formatDate(r.date), style: PdsType.h4),
              PdsBadge(
                label: _statusText(r.status),
                variant: _statusVariant(r.status),
              ),
            ],
          ),
          const SizedBox(height: PdsSpacing.md),
          Row(
            children: [
              const Icon(Icons.login, size: 16, color: PdsColors.mutedForeground),
              const SizedBox(width: PdsSpacing.xs + 2),
              Text(_formatTime(r.checkInTime), style: PdsType.small),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: PdsSpacing.sm),
                child: Icon(Icons.arrow_forward,
                    size: 16, color: PdsColors.mutedForeground),
              ),
              const Icon(Icons.logout, size: 16, color: PdsColors.mutedForeground),
              const SizedBox(width: PdsSpacing.xs + 2),
              Text(_formatTime(r.checkOutTime), style: PdsType.small),
              const Spacer(),
              Text(r.totalHours, style: PdsType.small),
            ],
          ),
          const SizedBox(height: PdsSpacing.sm),
          Row(
            children: [
              const Icon(Icons.location_on,
                  size: 16, color: PdsColors.mutedForeground),
              const SizedBox(width: PdsSpacing.xs + 2),
              Text(r.location, style: PdsType.muted),
            ],
          ),
        ],
      ),
    );
  }

  Color? _cellColor(DateTime date, List<AttendanceDay> records) {
    if (date.weekday == DateTime.sunday) return PdsColors.muted;
    if (records.isEmpty) return null;
    return _statusColor(records.first.status).withValues(alpha: 0.12);
  }

  PdsBadgeVariant _statusVariant(DayStatus s) => switch (s) {
        DayStatus.present => PdsBadgeVariant.success,
        DayStatus.absent => PdsBadgeVariant.destructive,
        DayStatus.late => PdsBadgeVariant.warning,
        DayStatus.leave => PdsBadgeVariant.primary,
        DayStatus.weekOff => PdsBadgeVariant.secondary,
      };

  Color _statusColor(DayStatus s) => switch (s) {
        DayStatus.present => PdsColors.success,
        DayStatus.absent => PdsColors.destructive,
        DayStatus.late => PdsColors.warning,
        DayStatus.leave => PdsColors.accent,
        DayStatus.weekOff => PdsColors.mutedForeground,
      };

  String _statusText(DayStatus s) => switch (s) {
        DayStatus.present => 'Present',
        DayStatus.absent => 'Absent',
        DayStatus.late => 'Late',
        DayStatus.leave => 'Leave',
        DayStatus.weekOff => 'Week Off',
      };

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String _formatDate(DateTime d) => '${d.day}/${d.month}/${d.year}';

  String _formatTime(DateTime? d) =>
      d == null ? '—' : '${d.hour}:${d.minute.toString().padLeft(2, '0')}';
}
