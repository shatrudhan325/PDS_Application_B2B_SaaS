import 'package:equatable/equatable.dart';

/// Today's attendance from GET /v1/m/attendance/today.
class AttendanceRecord extends Equatable {
  const AttendanceRecord({
    this.checkInTime,
    this.checkOutTime,
    this.attendanceStatus = '',
    this.locationType = '',
    required this.date,
  });

  final DateTime? checkInTime;
  final DateTime? checkOutTime;
  final String attendanceStatus;
  final String locationType;
  final DateTime date;

  bool get isCheckedIn => checkInTime != null && checkOutTime == null;

  /// Elapsed worked time, live while checked in. UI recomputes this each
  /// second from checkInTime.
  String get elapsedTime {
    if (checkInTime == null) return '0 hours, 0 minutes';
    final end = isCheckedIn ? DateTime.now() : (checkOutTime ?? checkInTime!);
    final diff = end.difference(checkInTime!);
    return '${diff.inHours} hours, ${diff.inMinutes.remainder(60)} minutes';
  }

  static String formatTime(DateTime? dateTime) {
    if (dateTime == null) return '—';
    final hour = dateTime.hour > 12
        ? dateTime.hour - 12
        : (dateTime.hour == 0 ? 12 : dateTime.hour);
    final minute = dateTime.minute.toString().padLeft(2, '0');
    final period = dateTime.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $period';
  }

  factory AttendanceRecord.empty() =>
      AttendanceRecord(date: DateTime.now());

  factory AttendanceRecord.fromJson(Map<String, dynamic> json) {
    DateTime? parse(Object? v) =>
        v == null ? null : DateTime.tryParse(v.toString());
    return AttendanceRecord(
      checkInTime: parse(json['checkInTime']),
      checkOutTime: parse(json['checkOutTime']),
      attendanceStatus: (json['attendanceStatus'] as String?) ?? '',
      locationType: (json['locationType'] as String?) ?? '',
      date: parse(json['date']) ?? DateTime.now(),
    );
  }

  @override
  List<Object?> get props =>
      [checkInTime, checkOutTime, attendanceStatus, locationType, date];
}
