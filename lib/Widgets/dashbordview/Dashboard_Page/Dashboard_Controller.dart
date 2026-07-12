import 'dart:async';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:pds_app/Widgets/Attandence/Attandence_History/attendance_db.dart';
import 'package:pds_app/Widgets/Attandence/Attandence_History/attendance_history_record.dart';
import 'package:pds_app/features/authentication/services/token_Decoder.dart';

class DashboardController extends GetxController {
  RxDouble deviceWidth = 0.0.obs;
  RxDouble deviceHeight = 0.0.obs;
  RxInt totalAttendance = 0.obs;

  RxString username = "Guest".obs;
  RxString role = "No Role".obs;

  Rx<DateTime> currentDateTime = DateTime.now().obs;
  Timer? _timer;

  void updateSize(double width, double height) {
    deviceWidth.value = width;
    deviceHeight.value = height;
  }

  Future<void> loadAttendanceStats() async {
    final records = await AttendanceDb.instance.getAllRecords();
    final completed = records
        .where((r) => r.status == RecordStatus.complete)
        .length;
    totalAttendance.value = completed;
  }

  Future<void> loadUserData() async {
    try {
      final name = await TokenDecoder.getUserName();
      final r = await TokenDecoder.getRole();
      username.value = (name != null && name.trim().isNotEmpty)
          ? name.trim()
          : "Engineer";
      role.value = (r != null && r.trim().isNotEmpty) ? r.trim() : "Engineer";
    } catch (e) {
      print("Error loading user data from token: $e");
    }
  }

  void _startClock() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      currentDateTime.value = DateTime.now();
    });
  }

  String get greeting {
    final hour = currentDateTime.value.hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  String get formattedDate {
    return DateFormat('EEEE, MMMM d').format(currentDateTime.value);
  }

  @override
  void onInit() {
    super.onInit();
    _startClock();
    loadAttendanceStats();
    loadUserData();
  }

  @override
  void onClose() {
    _timer?.cancel();
    super.onClose();
  }
}
