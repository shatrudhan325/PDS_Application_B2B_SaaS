import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:pds_app/Widgets/Attandence/Attandence_History/attendance_db.dart';
import 'package:pds_app/Widgets/Attandence/Attandence_History/attendance_history_record.dart';

/// Total-attendance count for the dashboard overview card. Reads the same
/// local sqflite cache the legacy DashboardController did — count of
/// RecordStatus.complete rows.
///
/// NOTE (carried over, not fixed): check-in/out never write to this local
/// table (the backend is the source of truth for attendance), so this count
/// is effectively always 0 today. Preserved as-is; flag if you'd like it
/// wired to a real backend count instead.
class DashboardStatsCubit extends Cubit<int> {
  DashboardStatsCubit() : super(0) {
    load();
  }

  Future<void> load() async {
    final records = await AttendanceDb.instance.getAllRecords();
    emit(records.where((r) => r.status == RecordStatus.complete).length);
  }
}
