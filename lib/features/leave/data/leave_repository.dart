import 'package:dio/dio.dart';

import 'package:pds_app/core/network/api_client.dart';
import 'package:pds_app/core/network/api_exception.dart';
import 'package:pds_app/core/network/error_mapper.dart';

import '../models/leave_request.dart';

class LeaveRepository {
  LeaveRepository(this._api);

  final ApiClient _api;

  /// GET /v1/w/leave/getallleaves — scope-filtered by the backend.
  /// Backend quirk: zero requests in scope returns 404, not 200 + [] —
  /// mapped to an empty list here.
  Future<List<LeaveRequest>> getAllLeaves() async {
    try {
      final response = await _api.dio.get(
        _api.w('/leave/getallleaves'),
        options: authzOptions(),
      );
      final data = response.data;
      print('getAllLeaves response data: $data');
      final list = data is List ? data : const <dynamic>[];
      return list
          .whereType<Map<String, dynamic>>()
          .map(LeaveRequest.fromJson)
          .toList()
        // Pending first, then newest start date first.
        ..sort((a, b) {
          if (a.isPending != b.isPending) return a.isPending ? -1 : 1;
          return b.startDate.compareTo(a.startDate);
        });
    } on DioException catch (e) {
      final mapped = mapDioError(e);
      if (mapped is NotFoundException) return const [];
      throw mapped;
    }
  }

  /// GET /v1/m/leave/get_leaves — the caller's own leave history.
  /// Backend quirk: no requests yet returns 404, mapped to an empty list.
  Future<List<LeaveRequest>> getMyLeaves() async {
    try {
      final response = await _api.dio.get(_api.m('/leave/get_leaves'));
      final data = response.data;
      final list = data is List
          ? data
          : data is Map
          ? (data['data'] as List? ?? [data])
          : const <dynamic>[];
      return list
          .whereType<Map<String, dynamic>>()
          .map(LeaveRequest.fromJson)
          .toList();
    } on DioException catch (e) {
      final mapped = mapDioError(e);
      if (mapped is NotFoundException) return const [];
      throw mapped;
    }
  }

  /// POST /v1/m/leave/create_leave — submit own leave request.
  /// Backend rejects a duplicate request for the same start date with 500.
  Future<void> createLeave({
    required String startDate,
    required String endDate,
    required String leaveRequestType,
    required String reason,
  }) async {
    try {
      await _api.dio.post(
        _api.m('/leave/create_leave'),
        data: {
          'startDate': startDate,
          'endDate': endDate,
          'leaveRequestType': leaveRequestType,
          'reason': reason,
        },
      );
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }

  /// POST /v1/w/leave/approveleave {id, leaveStatus, leaveType}.
  Future<void> decide({
    required int id,
    required String status,
    String leaveType = 'PAID',
  }) async {
    try {
      await _api.dio.post(
        _api.w('/leave/approveleave'),
        data: {'id': id, 'leaveStatus': status, 'leaveType': leaveType},
        options: authzOptions(),
      );
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }
}
