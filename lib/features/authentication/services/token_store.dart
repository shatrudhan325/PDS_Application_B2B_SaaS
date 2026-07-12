// LEGACY SHIM — delegates to the secure TokenStore in core/storage/.
// Kept only so existing callers compile unchanged; scheduled for deletion
// once all services use ApiClient/AuthRepository directly.
import 'package:pds_app/core/storage/token_store.dart';

class TokenStorage {
  static Future<void> saveAccessToken(String token) =>
      TokenStore.instance.save(access: token);

  static Future<String?> getAccessToken() => TokenStore.instance.accessToken();

  static Future<void> removeAccessToken() => TokenStore.instance.clear();

  static Future<void> saveRefreshToken(String token) async {
    final access = await TokenStore.instance.accessToken();
    await TokenStore.instance.save(access: access ?? '', refresh: token);
  }

  static Future<String?> getRefreshToken() =>
      TokenStore.instance.refreshToken();

  static Future<void> removeRefreshToken() async {
    // Legacy API had granular removal; full clear is the safe equivalent.
    await TokenStore.instance.clear();
  }

  static Future<void> clearAll() => TokenStore.instance.clear();
}
