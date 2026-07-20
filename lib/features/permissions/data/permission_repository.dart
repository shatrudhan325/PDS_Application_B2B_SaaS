import 'package:dio/dio.dart';

import 'package:pds_app/core/network/api_client.dart';
import 'package:pds_app/core/network/error_mapper.dart';

import '../models/permission_profile.dart';

class PermissionRepository {
  PermissionRepository(this._api);

  final ApiClient _api;

  /// GET /v1/w/role-configs/my-permissions — the caller's resolved profile.
  Future<PermissionProfile> fetchMyPermissions() async {
    try {
      final response = await _api.dio.get(
        _api.w('/role-configs/my-permissions'),
      );
      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw DioException(
          requestOptions: response.requestOptions,
          response: response,
          message: 'Unexpected my-permissions response shape',
        );
      }
      print('PermissionRepository.fetchMyPermissions: $data');
      return PermissionProfile.fromJson(data);
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }
}
