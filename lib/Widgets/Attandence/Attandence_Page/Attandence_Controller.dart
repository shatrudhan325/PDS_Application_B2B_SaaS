import 'dart:async';
import 'dart:convert';
import 'package:get/get.dart';
import 'Attandence_Model.dart';
import 'Attandence_Service.dart';
import 'package:pds_app/features/Tag%20Location/Tag_Location_Logic.dart';
import 'package:pds_app/core/constants/error_popup.dart';

class AttendanceController extends GetxController {
  final AttendanceService _service = AttendanceService();

  final attendanceRecord = AttendanceRecord(
    attendanceStatus: '',
    locationType: '',
    date: DateTime.now(),
  ).obs;

  final elapsedTime = '0 hours, 0 minutes'.obs;

  final RxBool _isSending = false.obs;
  bool get isSending => _isSending.value;

  final RxBool isLocationExpanded = true.obs;

  final Rxn<AttendanceLocationData> lastLocation =
  Rxn<AttendanceLocationData>();

  // ignore: unused_field
  Timer? _timer;

  @override
  void onInit() {
    super.onInit();
    fetchTodayLog();
    _startTimer();
  }

  void updateLocation(AttendanceLocationData loc) {
    lastLocation.value = loc;
  }

  // ---------------- FETCH TODAY LOG ----------------
  Future<void> fetchTodayLog() async {
    try {
      final data = await _service.getTodayAttendance();
      if (data == null) return;

      attendanceRecord.value = data;
      elapsedTime.value = data.elapsedTime;
    } catch (e) {
      // AppPopup.error(
      //   message: e.toString().replaceFirst('Exception: ', ''),
      // );
    }
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (attendanceRecord.value.isCheckedIn) {
        elapsedTime.value = attendanceRecord.value.elapsedTime;
      }
    });
  }

  bool get canCheckInToday =>
      attendanceRecord.value.checkOutTime == null;

  // ---------------- CHECK IN ----------------
  Future<void> handleCheckIn() async {
    if (_isSending.value ||
        lastLocation.value == null ||
        !canCheckInToday) return;

    _isSending.value = true;

    try {
      final res = await _service.postAttendance(
        action: 'check_in',
        loc: lastLocation.value!,
      );

      if (res.statusCode == 200 || res.statusCode == 201) {
        await fetchTodayLog();
      } else {
        AppPopup.error(
          message: _service.extractBackendError(
            jsonDecode(res.body),
          ),
        );
      }
    } catch (e) {
      AppPopup.error(message: 'Network error');
    } finally {
      _isSending.value = false;
    }
  }

  // ---------------- CHECK OUT ----------------
  Future<void> handleCheckOut() async {
    if (_isSending.value ||
        !attendanceRecord.value.isCheckedIn ||
        lastLocation.value == null) return;

    _isSending.value = true;

    try {
      final res = await _service.postAttendance(
        action: 'check_out',
        loc: lastLocation.value!,
      );

      if (res.statusCode == 200 || res.statusCode == 201) {
        await fetchTodayLog();
      } else {
        AppPopup.error(
          message: _service.extractBackendError(
            jsonDecode(res.body),
          ),
        );
      }
    } catch (e) {
      AppPopup.error(message: 'Network error');
    } finally {
      _isSending.value = false;
    }
  }
}

