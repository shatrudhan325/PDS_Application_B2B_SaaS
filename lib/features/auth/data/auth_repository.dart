import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:pds_app/Widgets/Attandence/Attandence_History/attendance_db.dart';
import 'package:pds_app/Widgets/Notifications/push_notification_service.dart';
import 'package:pds_app/core/device/device_identity.dart';
import 'package:pds_app/core/network/api_client.dart';
import 'package:pds_app/core/network/api_exception.dart';
import 'package:pds_app/core/network/error_mapper.dart';
import 'package:pds_app/core/session/session.dart';
import 'package:pds_app/core/storage/token_store.dart';

/// Owns the session lifecycle against the backend:
/// login (device-bound mobile flow), restore, logout + local wipe.
class AuthRepository {
  AuthRepository(this._api, this._device);

  final ApiClient _api;
  final DeviceIdentity _device;

  static const _lastIdentityKey = 'last_identity';

  /// POST /v1/m/auth/login.
  ///
  /// Backend quirks handled here:
  /// - 200 with a NULL body = wrong password / device / phone
  ///   → [NullBodyLoginException].
  /// - 400 = app version below minimum → [ValidationException] with the
  ///   server's "Please update the app..." message.
  Future<Session> login({
    required String username,
    required String password,
  }) async {
    final simFuture = _device.simPhoneNumber();
    final deviceIdFuture = _device.persistentDeviceId();
    final versionFuture = _device.appVersion();

    final body = <String, dynamic>{
      'username': username.trim(),
      'password': password.trim(),
      'phoneNumber': (await simFuture) ?? '',
      'buildNumber': (await deviceIdFuture) ?? '',
      'applicationVersion': await versionFuture,
    };

    try {
      final response = await _api.dio.post(_api.m('/auth/login'), data: body);

      final data = response.data;
      print('Login response: ${response.data}');
      print("token data: ${data['accessToken']}");
      if (data is! Map || data['accessToken'] == null) {
        // Known backend bug: silent failures come back 200 + null body.
        throw const NullBodyLoginException();
      }

      final access = data['accessToken'] as String;
      final refresh = data['refreshToken'] as String?;
      await TokenStore.instance.save(access: access, refresh: refresh);

      final session = Session.fromJwt(access);
      await _wipeOnIdentitySwitch(session);
      return session;
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }

  /// Rebuilds the session from a stored, unexpired access token.
  /// Returns null when there is no usable session (→ login screen).
  Future<Session?> restoreSession() async {
    final access = await TokenStore.instance.accessToken();
    if (access == null || access.isEmpty) return null;
    try {
      final session = Session.fromJwt(access);
      if (session.isExpired) {
        // The refresh interceptor will renew on the first request; but if
        // there's no refresh token either, treat as logged out now.
        final refresh = await TokenStore.instance.refreshToken();
        if (refresh == null || refresh.isEmpty) return null;
      }
      return session;
    } catch (_) {
      // Undecodable token — clear and force login.
      await TokenStore.instance.clear();
      return null;
    }
  }

  /// FCM unregister (needs the Bearer, so it runs first), best-effort
  /// server logout, then local wipe.
  Future<void> logout() async {
    try {
      await PushNotificationService.instance.unregisterDevice();
    } catch (e) {
      debugPrint('FCM unregister failed (continuing logout): $e');
    }
    try {
      // Mobile logout — flips isOnline/isLoggedIn=false on the user record.
      // Deliberately /session/logout, not /auth/logout: JwtAuthFilter skips
      // the whole /v1/m/auth/** prefix so a logout there would never see
      // the caller's identity. Best-effort: the JWT stays valid until
      // expiry either way, so local wipe below is the real logout.
      await _api.dio.post(_api.m('/session/logout'));
    } catch (e) {
      debugPrint('Server logout failed (continuing local logout): $e');
    }
    await wipeLocalSession();
  }

  /// POST /v1/m/session/change-password — change the caller's own password.
  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
    required String confirmNewPassword,
  }) async {
    try {
      await _api.dio.post(
        _api.m('/session/change-password'),
        data: {
          'oldPassword': oldPassword,
          'newPassword': newPassword,
          'confirmNewPassword': confirmNewPassword,
        },
      );
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }

  /// Clears everything user/tenant-scoped. Keeps device-scoped identity:
  /// the persistent device id (server device-binding) and the cached SIM
  /// number.
  Future<void> wipeLocalSession() async {
    await TokenStore.instance.clear();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('android_id');
  }

  /// Multi-tenant safety: if a different user/tenant logs in on this
  /// device, wipe locally cached data so tenant A's records never show
  /// under tenant B.
  Future<void> _wipeOnIdentitySwitch(Session session) async {
    final prefs = await SharedPreferences.getInstance();
    final last = prefs.getString(_lastIdentityKey);
    if (last != null && last != session.identityKey) {
      await _clearTenantScopedCaches();
    }
    await prefs.setString(_lastIdentityKey, session.identityKey);
  }

  Future<void> _clearTenantScopedCaches() async {
    // Attendance history sqlite cache is per-user data — must not survive
    // a user/tenant switch.
    try {
      await AttendanceDb.instance.clearAll();
    } catch (e) {
      debugPrint('Attendance cache wipe skipped: $e');
    }
  }
}
