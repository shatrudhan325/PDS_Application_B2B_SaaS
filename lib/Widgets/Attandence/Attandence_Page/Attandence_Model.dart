// class AttendanceRecord {
//   final DateTime? checkInTime;
//   final DateTime? checkOutTime;
//   final bool isCheckedIn;
//
//   AttendanceRecord({
//     this.checkInTime,
//     this.checkOutTime,
//     this.isCheckedIn = false,
//   });
//
//   /// Logic: Calculates difference between start and end (or now)
//   String getElapsedTime() {
//     if (checkInTime == null) return '0 hours, 0 minutes';
//
//     final endTime = isCheckedIn
//         ? DateTime.now()
//         : (checkOutTime ?? checkInTime!);
//     final duration = endTime.difference(checkInTime!);
//
//     final hours = duration.inHours;
//     final minutes = duration.inMinutes.remainder(60);
//
//     return '$hours hours, $minutes minutes';
//   }
//
//   /// Formatter: Converts DateTime to 12-hour format (e.g., 10:30 AM)
//   static String formatTime(DateTime? dateTime) {
//     if (dateTime == null) return '—';
//
//     final hour = dateTime.hour > 12
//         ? dateTime.hour - 12
//         : (dateTime.hour == 0 ? 12 : dateTime.hour);
//     final minute = dateTime.minute.toString().padLeft(2, '0');
//     final period = dateTime.hour >= 12 ? 'PM' : 'AM';
//
//     return '$hour:$minute $period';
//   }
//
//   /// Helper for updating specific fields in the record
//   AttendanceRecord copyWith({
//     DateTime? checkInTime,
//     DateTime? checkOutTime,
//     bool? isCheckedIn,
//   }) {
//     return AttendanceRecord(
//       checkInTime: checkInTime ?? this.checkInTime,
//       checkOutTime: checkOutTime ?? this.checkOutTime,
//       isCheckedIn: isCheckedIn ?? this.isCheckedIn,
//     );
//   }
// }
//
// class ApiResult {
//   final bool success;
//   final String? message;
//   ApiResult({required this.success, this.message});
// }
//
// // class TodeyAttandencerecord {
// //   final String? name;
// //   final String? checkInTime;
// //   final String? checkOutTime;
// //   final String? date;
// //   final String? status;
// //   final double? checkInLat;
// //   final double? checkInLong;
//
// //   TodeyAttandencerecord({
// //     this.name,
// //     this.checkInTime,
// //     this.checkOutTime,
// //     this.date,
// //     this.status,
// //     this.checkInLat,
// //     this.checkInLong,
// //   });
//
// //   factory TodeyAttandencerecord.fromJson(Map<String, dynamic> json) {
// //     return TodeyAttandencerecord(
// //       name: json['name'],
// //       checkInTime: json['checkInTime'],
// //       checkOutTime: json['checkOutTime'],
// //       date: json['date'],
// //       status: json['status'],
// //       checkInLat: json['checkInLatitude']?.toDouble(),
// //       checkInLong: json['checkInLongitude']?.toDouble(),
// //     );
// //   }
//
// //   bool get isCheckedIn => checkInTime != null && checkOutTime == null;
//
// //   static String formatTime(String? timeStr) {
// //     if (timeStr == null || timeStr.isEmpty) return "—";
// //     // Returns HH:mm format
// //     return timeStr.length >= 5 ? timeStr.substring(0, 5) : timeStr;
// //   }
//
// //   Future<dynamic> getTodayLog() async {}
// // }




//Updated Code
class AttendanceRecord {
  final DateTime? checkInTime;
  final DateTime? checkOutTime;
  final String attendanceStatus;
  final String locationType;
  final DateTime date;

  AttendanceRecord({
    this.checkInTime,
    this.checkOutTime,
    required this.attendanceStatus,
    required this.locationType,
    required this.date,
  });

  /// UI depends on this
  bool get isCheckedIn =>
      checkInTime != null && checkOutTime == null;

  /// UI depends on this
  String get elapsedTime {
    if (checkInTime == null) return '0 hours, 0 minutes';

    final end =
    isCheckedIn ? DateTime.now() : (checkOutTime ?? checkInTime!);
    final diff = end.difference(checkInTime!);

    return '${diff.inHours} hours, ${diff.inMinutes.remainder(60)} minutes';
  }

  /// UI depends on this
  static String formatTime(DateTime? dateTime) {
    if (dateTime == null) return '—';

    final hour = dateTime.hour > 12
        ? dateTime.hour - 12
        : (dateTime.hour == 0 ? 12 : dateTime.hour);
    final minute = dateTime.minute.toString().padLeft(2, '0');
    final period = dateTime.hour >= 12 ? 'PM' : 'AM';

    return '$hour:$minute $period';
  }

  /// Backend mapper
  factory AttendanceRecord.fromJson(Map<String, dynamic> json) {
    return AttendanceRecord(
      checkInTime: json['checkInTime'] != null
          ? DateTime.parse(json['checkInTime'])
          : null,
      checkOutTime: json['checkOutTime'] != null
          ? DateTime.parse(json['checkOutTime'])
          : null,
      attendanceStatus: json['attendanceStatus'] ?? '',
      locationType: json['locationType'] ?? '',
      date: DateTime.parse(json['date']),
    );
  }
}

