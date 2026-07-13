import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:pds_app/core/network/api_exception.dart';

import '../data/attendance_repository.dart';
import '../models/attendance_day.dart';

enum HistoryStatus { loading, ready, failure }

class AttendanceHistoryState extends Equatable {
  const AttendanceHistoryState({
    this.status = HistoryStatus.loading,
    this.byDay = const {},
  });

  final HistoryStatus status;

  /// Keyed by date-only (year/month/day) for O(1) calendar cell lookups.
  final Map<DateTime, List<AttendanceDay>> byDay;

  List<AttendanceDay> forDay(DateTime date) =>
      byDay[DateTime(date.year, date.month, date.day)] ?? const [];

  @override
  List<Object?> get props => [status, byDay];
}

class AttendanceHistoryCubit extends Cubit<AttendanceHistoryState> {
  AttendanceHistoryCubit(this._repository)
      : super(const AttendanceHistoryState()) {
    load();
  }

  final AttendanceRepository _repository;

  Future<void> load() async {
    emit(const AttendanceHistoryState(status: HistoryStatus.loading));
    final now = DateTime.now();
    final prev = DateTime(now.year, now.month - 1);
    try {
      // Current + previous month, same as the legacy screen.
      final results = await Future.wait([
        _repository.getMonthlyAttendance(month: now.month, year: now.year),
        _repository.getMonthlyAttendance(month: prev.month, year: prev.year),
      ]);

      final today = DateTime(now.year, now.month, now.day);
      final byDay = <DateTime, List<AttendanceDay>>{};
      for (final record in [...results[0], ...results[1]]) {
        final d = DateTime(record.date.year, record.date.month, record.date.day);
        if (d.isAfter(today)) continue; // never show future days
        byDay.putIfAbsent(d, () => []).add(record);
      }
      emit(AttendanceHistoryState(status: HistoryStatus.ready, byDay: byDay));
    } on ApiException {
      emit(const AttendanceHistoryState(status: HistoryStatus.failure));
    }
  }
}
