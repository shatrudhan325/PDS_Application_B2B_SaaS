import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../config/env.dart';
import '../storage/token_store.dart';

/// Injects the Bearer token and performs single-flight refresh-on-401.
///
/// Refresh contract (backend): there is NO mobile /auth/refresh — a new
/// token pair is obtained by POSTing {refreshToken} back to
/// /v1/m/auth/login. Do not change this without a backend change.
///
/// On a definitive refresh rejection (refresh token missing/rejected by the
/// server) [onSessionInvalid] fires so the AuthBloc can force logout.
/// A network failure during refresh does NOT invalidate the session —
/// offline is not expired.
class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._dio, this._env, {required this.onSessionInvalid});

  final Dio _dio;
  final AppEnv _env;
  final void Function([String? message]) onSessionInvalid;

  Completer<bool>? _refreshCompleter;

  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await TokenStore.instance.accessToken();
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    final requestOptions = err.requestOptions;
    final isLoginCall = requestOptions.path.endsWith('/auth/login');

    // Backend reports the session was ended by a login elsewhere (or
    // otherwise force-closed) — this is definitive, not a token-expiry
    // that a refresh could fix. Log out immediately, skip the refresh dance.
    final forcedLogoutMessage = _forcedLogoutMessage(err.response?.data);
    if (forcedLogoutMessage != null) {
      onSessionInvalid(forcedLogoutMessage);
      return handler.next(err);
    }

    if (err.response?.statusCode != 401 ||
        requestOptions.extra['retried'] == true ||
        isLoginCall) {
      return handler.next(err);
    }

    final refreshed = await _refreshSingleFlight();
    if (!refreshed) {
      return handler.next(err);
    }

    try {
      final newToken = await TokenStore.instance.accessToken();
      final opts = Options(
        method: requestOptions.method,
        headers: Map<String, dynamic>.from(requestOptions.headers),
        responseType: requestOptions.responseType,
        extra: {...requestOptions.extra, 'retried': true},
      );
      if (newToken != null && newToken.isNotEmpty) {
        opts.headers?['Authorization'] = 'Bearer $newToken';
      }
      final cloneResp = await _dio.request(
        requestOptions.path,
        data: requestOptions.data,
        queryParameters: requestOptions.queryParameters,
        options: opts,
      );
      return handler.resolve(cloneResp);
    } on DioException catch (retryErr) {
      return handler.next(retryErr);
    } catch (_) {
      return handler.next(err);
    }
  }

  /// Returns the backend's message when the response is a forced logout
  /// (e.g. `{"error": "Unauthorized", "message": "Session ended - logged in
  /// from another device"}`), null otherwise.
  String? _forcedLogoutMessage(dynamic data) {
    if (data is! Map) return null;
    final error = data['error'];
    final message = data['message'];
    if (error != 'Unauthorized' || message is! String) return null;
    final normalized = message.toLowerCase();
    if (normalized.contains('another device') ||
        normalized.contains('session ended')) {
      return message;
    }
    return null;
  }

  Future<bool> _refreshSingleFlight() async {
    final inFlight = _refreshCompleter;
    if (inFlight != null) return inFlight.future;

    final completer = Completer<bool>();
    _refreshCompleter = completer;
    bool result = false;
    try {
      result = await _performRefresh();
    } finally {
      completer.complete(result);
      _refreshCompleter = null;
    }
    return result;
  }

  /// Returns true when a new access token was stored. Fires
  /// [onSessionInvalid] only on a definitive rejection.
  Future<bool> _performRefresh() async {
    final refreshToken = await TokenStore.instance.refreshToken();
    if (refreshToken == null || refreshToken.isEmpty) {
      onSessionInvalid();
      return false;
    }

    final plain = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        headers: {'Content-Type': 'application/json'},
      ),
    );

    try {
      final response = await plain.post(
        '${_env.mobileBase}/auth/login',
        data: {'refreshToken': refreshToken},
      );

      final data = response.data;
      if ((response.statusCode == 200 || response.statusCode == 201) &&
          data is Map) {
        final newAccess = data['accessToken'] as String?;
        final newRefresh = data['refreshToken'] as String?;
        if (newAccess != null && newAccess.isNotEmpty) {
          await TokenStore.instance
              .save(access: newAccess, refresh: newRefresh);
          return true;
        }
      }
      // 200 with null/invalid body = the backend's silent rejection.
      onSessionInvalid();
      return false;
    } on DioException catch (e) {
      if (e.response != null) {
        // Server answered and said no — the refresh token is dead.
        onSessionInvalid();
      }
      // No response = network problem: keep the session, let the
      // original error propagate.
      debugPrint('Token refresh failed: ${e.message}');
      return false;
    } finally {
      plain.close(force: true);
    }
  }
}
