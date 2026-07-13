import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:pds_app/core/network/api_exception.dart';

import '../data/attendance_repository.dart';
import '../models/attendance_location_data.dart';
import '../models/attendance_record.dart';

class AttendanceTrackingState extends Equatable {
  AttendanceTrackingState({
    AttendanceRecord? record,
    this.sending = false,
    this.notice,
    this.noticeSeq = 0,
  }) : record = record ?? AttendanceRecord.empty();

  final AttendanceRecord record;
  final bool sending;

  /// One-shot error message for a snackbar (seq changes so repeats fire).
  final String? notice;
  final int noticeSeq;

  AttendanceTrackingState copyWith({
    AttendanceRecord? record,
    bool? sending,
    String? notice,
    int? noticeSeq,
  }) {
    return AttendanceTrackingState(
      record: record ?? this.record,
      sending: sending ?? this.sending,
      notice: notice ?? this.notice,
      noticeSeq: noticeSeq ?? this.noticeSeq,
    );
  }

  @override
  List<Object?> get props => [record, sending, notice, noticeSeq];
}

/// Owns today's attendance record and the check-in/out actions. The 1-second
/// elapsed timer lives in the page (recomputed from record.checkInTime), not
/// here — no per-second state churn.
class AttendanceTrackingCubit extends Cubit<AttendanceTrackingState> {
  AttendanceTrackingCubit(this._repository)
      : super(AttendanceTrackingState()) {
    fetchToday();
  }

  final AttendanceRepository _repository;

  bool get _canCheckInToday => state.record.checkOutTime == null;

  Future<void> fetchToday() async {
    try {
      final record = await _repository.getTodayAttendance();
      if (record != null) emit(state.copyWith(record: record));
    } on ApiException {
      // Matches legacy: a failed today-fetch is silent; the empty record
      // (Ready to Start) stays shown.
    }
  }

  Future<void> checkIn(AttendanceLocationData? loc) async {
    if (state.sending || loc == null || !_canCheckInToday) return;
    await _mark('CHECK-IN', loc);
  }

  Future<void> checkOut(AttendanceLocationData? loc) async {
    if (state.sending || !state.record.isCheckedIn || loc == null) return;
    await _mark('CHECK-OUT', loc);
  }

  Future<void> _mark(String type, AttendanceLocationData loc) async {
    emit(state.copyWith(sending: true));
    try {
      await _repository.markAttendance(type: type, loc: loc);
      await fetchToday();
      emit(state.copyWith(sending: false));
    } on ApiException catch (e) {
      emit(state.copyWith(
        sending: false,
        notice: e.message,
        noticeSeq: state.noticeSeq + 1,
      ));
    }
  }
}
