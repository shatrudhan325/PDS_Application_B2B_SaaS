import 'package:shared_preferences/shared_preferences.dart';

import 'token_store.dart';

/// One-time migration of tokens out of plaintext SharedPreferences into
/// secure storage. Idempotent: guarded by a done-flag, and a crash midway
/// leaves the prefs values in place for the next attempt.
class LegacyTokenMigration {
  static const _doneFlag = 'token_migration_done_v1';

  static Future<void> run() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_doneFlag) == true) return;

    // Priority: canonical key first, then the raw bridge key.
    final access =
        prefs.getString('access_token') ?? prefs.getString('accessToken');
    final refresh = prefs.getString('refresh_token');

    if (access != null && access.isNotEmpty) {
      await TokenStore.instance.save(access: access, refresh: refresh);
    }

    await prefs.remove('access_token');
    await prefs.remove('refresh_token');
    await prefs.remove('accessToken');
    await prefs.remove('auth_token');
    await prefs.setBool(_doneFlag, true);
  }
}
