import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// The single source of truth for auth tokens, backed by secure storage.
///
/// Replaces the two legacy SharedPreferences-based `TokenStorage` classes
/// (which now delegate here) and the raw `accessToken` pref write.
class TokenStore {
  TokenStore._();

  static final TokenStore instance = TokenStore._();

  static const _storage = FlutterSecureStorage();

  static const _accessTokenKey = 'access_token';
  static const _refreshTokenKey = 'refresh_token';

  Future<String?> accessToken() async {
    try {
      return await _storage.read(key: _accessTokenKey);
    } catch (_) {
      // A corrupt secure-storage entry should force re-login, not crash.
      return null;
    }
  }

  Future<String?> refreshToken() async {
    try {
      return await _storage.read(key: _refreshTokenKey);
    } catch (_) {
      return null;
    }
  }

  Future<void> save({required String access, String? refresh}) async {
    await _storage.write(key: _accessTokenKey, value: access);
    if (refresh != null && refresh.isNotEmpty) {
      await _storage.write(key: _refreshTokenKey, value: refresh);
    }
  }

  Future<void> clear() async {
    await _storage.delete(key: _accessTokenKey);
    await _storage.delete(key: _refreshTokenKey);
  }
}
