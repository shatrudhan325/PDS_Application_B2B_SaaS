import 'package:dio/dio.dart';

import 'package:pds_app/core/network/api_client.dart';
import 'package:pds_app/core/network/api_exception.dart';
import 'package:pds_app/core/network/error_mapper.dart';

import '../models/attendance_day.dart';
import '../models/attendance_location_data.dart';
import '../models/attendance_record.dart';
import '../models/location_tag_info.dart';

class AttendanceRepository {
  AttendanceRepository(this._api);

  final ApiClient _api;

  /// GET /v1/m/attendance/bymonth?month=&year= — one month of own history.
  /// month is 1-12. Empty months now return 200 + [] (backend fixed).
  Future<List<AttendanceDay>> getMonthlyAttendance({
    required int month,
    required int year,
  }) async {
    try {
      final response = await _api.dio.get(
        _api.m('/attendance/bymonth'),
        queryParameters: {'month': '$month', 'year': '$year'},
      );
      final data = response.data;
      final list = data is List
          ? data
          : data is Map
              ? [data]
              : const <dynamic>[];
      return list
          .whereType<Map<String, dynamic>>()
          .map(AttendanceDay.fromJson)
          .toList();
    } on DioException catch (e) {
      final mapped = mapDioError(e);
      if (mapped is NotFoundException) return const [];
      throw mapped;
    }
  }

  /// GET /v1/m/attendance/today — today's own attendance record.
  /// Returns null when there's no record yet (backend 404 / plain-text body).
  Future<AttendanceRecord?> getTodayAttendance() async {
    try {
      final response = await _api.dio.get(_api.m('/attendance/today'));
      final data = response.data;
      if (data is Map<String, dynamic>) return AttendanceRecord.fromJson(data);
      return null;
    } on DioException catch (e) {
      final mapped = mapDioError(e);
      if (mapped is NotFoundException) return null;
      throw mapped;
    }
  }

  /// POST /v1/m/attendance/mark_attendance — check in / check out.
  /// [type] is 'CHECK-IN' or 'CHECK-OUT'. Payload matches the legacy screen.
  Future<void> markAttendance({
    required String type,
    required AttendanceLocationData loc,
  }) async {
    try {
      await _api.dio.post(
        _api.m('/attendance/mark_attendance'),
        data: {
          'myLatitude': loc.latitude.toStringAsFixed(5),
          'myLongitude': loc.longitude.toStringAsFixed(5),
          'isMock': loc.isMock.toString(),
          'address': loc.address,
          'accuracy': loc.accuracy.toStringAsFixed(2),
          'type': type,
        },
      );
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }

  /// GET /v1/m/attendance/getlocationtaginfo — the caller's base-location tag.
  Future<LocationTagInfo> getLocationTagInfo() async {
    try {
      final response = await _api.dio.get(_api.m('/attendance/getlocationtaginfo'));
      final data = response.data;
      if (data is Map<String, dynamic>) return LocationTagInfo.fromJson(data);
      // Plain-text "No Data found" (404 body) or unexpected shape → untagged.
      return const LocationTagInfo();
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }

  /// POST /v1/m/attendance/setlocationtag — one-time base-location tag.
  /// Fields mirror the legacy payload exactly; the server binds the device.
  Future<void> setLocationTag({
    required String myLatitude,
    required String myLongitude,
    required String isMock,
    required String address,
    required String accuracy,
    required String buildNumber,
  }) async {
    try {
      await _api.dio.post(
        _api.m('/attendance/setlocationtag'),
        data: {
          'myLatitude': myLatitude,
          'myLongitude': myLongitude,
          'isMock': isMock,
          'address': address,
          'accuracy': accuracy,
          'buildNumber': buildNumber,
          'type': '',
        },
      );
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }
}
