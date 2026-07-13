import 'package:equatable/equatable.dart';

/// A single day's attendance from GET /v1/m/attendance/bymonth.
/// (Named AttendanceDay to avoid clashing with the sqflite-backed
/// AttendanceHistoryRecord used by the dashboard count.)
enum DayStatus { present, absent, late, leave, weekOff }

class AttendanceDay extends Equatable {
  const AttendanceDay({
    required this.date,
    required this.status,
    required this.totalHours,
    required this.location,
    this.checkInTime,
    this.checkOutTime,
  });

  final DateTime date;
  final DayStatus status;
  final String totalHours;
  final String location;
  final DateTime? checkInTime;
  final DateTime? checkOutTime;

  factory AttendanceDay.fromJson(Map<String, dynamic> json) {
    DateTime? parse(Object? v) =>
        v == null ? null : DateTime.tryParse(v.toString());

    final checkIn = parse(json['checkInTime']);
    final checkOut = parse(json['checkOutTime']);

    var totalHours = 'Incomplete';
    if (checkIn != null && checkOut != null) {
      final diff = checkOut.difference(checkIn);
      totalHours = '${diff.inHours}h ${diff.inMinutes % 60}m';
    }

    final statusStr =
        (json['attendanceStatus'] ?? '').toString().toUpperCase();
    final status = switch (statusStr) {
      'PRESENT' => DayStatus.present,
      'ABSENT' => DayStatus.absent,
      'LATE' => DayStatus.late,
      'LEAVE' => DayStatus.leave,
      'WEEK_OFF' => DayStatus.weekOff,
      _ => DayStatus.absent,
    };

    return AttendanceDay(
      date: parse(json['date']) ?? DateTime.now(),
      status: status,
      totalHours: totalHours,
      location: (json['locationType'] as String?) ?? 'Remote',
      checkInTime: checkIn,
      checkOutTime: checkOut,
    );
  }

  @override
  List<Object?> get props =>
      [date, status, totalHours, location, checkInTime, checkOutTime];
}
