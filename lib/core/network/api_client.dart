import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../config/env.dart';
import 'auth_interceptor.dart';

/// The single Dio stack for the whole app.
///
/// Repositories build URLs with [m] (mobile surface, /v1/m) or [w]
/// (web/admin surface, /v1/w) and mark permission-guarded calls with
/// `options: authzOptions()` so the error mapper can apply the
/// 500-means-maybe-403 rule.
class ApiClient {
  ApiClient(this._env, {required void Function([String? message]) onSessionInvalid})
      : dio = Dio(
          BaseOptions(
            connectTimeout: const Duration(seconds: 20),
            receiveTimeout: const Duration(seconds: 20),
            headers: {'Content-Type': 'application/json'},
          ),
        ) {
    dio.interceptors.add(
      AuthInterceptor(dio, _env, onSessionInvalid: onSessionInvalid),
    );
    if (kDebugMode) {
      dio.interceptors.add(LogInterceptor(requestBody: true, responseBody: true));
    }
  }

  final AppEnv _env;
  final Dio dio;

  /// Mobile surface URL: m('/attendance/today') → {host}/v1/m/attendance/today
  String m(String path) => '${_env.mobileBase}$path';

  /// Web/admin surface URL: w('/leave/getallleaves') → {host}/v1/w/leave/getallleaves
  String w(String path) => '${_env.webBase}$path';
}

/// Options for endpoints protected by hasAuthority(...) server-side.
Options authzOptions({Options? base}) {
  final o = base ?? Options();
  return o.copyWith(extra: {...?o.extra, 'authz': true});
}
