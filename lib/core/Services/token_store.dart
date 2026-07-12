// LEGACY SHIM — delegates to the secure TokenStore in core/storage/.
// This class used to write 'auth_token' but read 'accessToken' (a mismatch
// that only worked because AuthService wrote the raw pref). Both paths now
// resolve to the single secure store. Scheduled for deletion.
import 'package:pds_app/core/storage/token_store.dart';

class TokenStorage {
  /// Save token
  static Future<void> saveToken(String token) =>
      TokenStore.instance.save(access: token);

  /// Get token
  static Future<String?> getToken() => TokenStore.instance.accessToken();

  /// Remove token on logout
  static Future<void> clearToken() => TokenStore.instance.clear();
}
