import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:pds_app/core/apiConfig/config.dart';
import 'package:pds_app/core/Services/token_store.dart';
import 'package:pds_app/features/Tag%20Location/Tag_Location_Logic.dart';
import 'Attandence_Model.dart';

class AttendanceService {
  // Check In / Check Out
  Future<http.Response> postAttendance({
    required String action,
    required AttendanceLocationData loc,
  }) async {
    final token = await TokenStorage.getToken();

    final payload = {
      'myLatitude': loc.latitude.toStringAsFixed(5),
      'myLongitude': loc.longitude.toStringAsFixed(5),
      'isMock': loc.isMock.toString(),
      'address': loc.address,
      'accuracy': loc.accuracy.toStringAsFixed(2),
      'type': action == 'check_in' ? 'CHECK-IN' : 'CHECK-OUT',
    };

    final data = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/attendance/mark_attendance'),
      headers: {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
      body: jsonEncode(payload),
    );

    print('Attendance Response: ${data.body}');
    return data;
  }

  /// GET – Today Attendancer
  Future<AttendanceRecord?> getTodayAttendance() async {
    final token = await TokenStorage.getToken();

    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/attendance/today'),
      headers: {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
    );

    final body = jsonDecode(response.body);
    print('Attendance Response: $body');

    if (response.statusCode == 200) {
      return AttendanceRecord.fromJson(body);
    } else {
      throw Exception(extractBackendError(body));
    }
  }

  String extractBackendError(dynamic body) {
    if (body is Map<String, dynamic>) {
      return body['exception'] ??
          body['httpStatus'] ??
          body['message'] ??
          'Error';
    }
    return 'Unexpected error occurred';
  }
}
