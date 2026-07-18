// import 'package:shared_preferences/shared_preferences.dart';
// import 'package:android_id/android_id.dart';

// class DeviceInfoService {
//   static const String _androidIdKey = 'android_id';

//   /// Get & cache Android ID in SharedPreferences
//   static Future<String?> getAndroidId() async {
//     try {
//       final prefs = await SharedPreferences.getInstance();

//       // Use cached value if present
//       final cached = prefs.getString(_androidIdKey);
//       if (cached != null && cached.isNotEmpty) {
//         print('Using cached Android ID: $cached');
//         return cached;
//       }

//       // Otherwise fetch from plugin
//       final androidIdPlugin = AndroidId();
//       final String? androidId = await androidIdPlugin.getId();

//       if (androidId != null && androidId.isNotEmpty) {
//         await prefs.setString(_androidIdKey, androidId);
//         print('Fetched & saved Android ID: $androidId');
//       } else {
//         print('Android ID is null or empty');
//       }

//       return androidId;
//     } catch (e) {
//       print('Error getting Android ID: $e');
//       return null;
//     }
//   }

//   /// Get saved Android ID (no fresh fetch)
//   static Future<String?> getSavedAndroidId() async {
//     final prefs = await SharedPreferences.getInstance();
//     return prefs.getString(_androidIdKey);
//   }

//   /// Optional: clear cached Android ID (e.g. on logout)
//   static Future<void> clearAndroidId() async {
//     final prefs = await SharedPreferences.getInstance();
//     await prefs.remove(_androidIdKey);
//   }
// }

// previous code  geting android id.
//new code
// import 'dart:io';
// import 'package:device_info_plus/device_info_plus.dart';
//
// class AndroidOsBuildNumberService {
//   static final DeviceInfoPlugin _deviceInfo = DeviceInfoPlugin();
//
//   static Future<String?> getOsBuildNumber() async {
//     if (!Platform.isAndroid) return null;
//
//     try {
//       final androidInfo = await _deviceInfo.androidInfo;
//       return androidInfo.version.incremental;
//     } catch (e) {
//       print('Error getting OS build number: $e');
//       return null;
//     }
//   }
// }

//store android os build number in sqlite database
import 'dart:io';
import 'dart:math';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class PersistentDeviceIdService {
  static Database? _database;

  // Singleton database getter
  static Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB();
    return _database!;
  }

  static Future<Database> _initDB() async {
    final path = join(await getDatabasesPath(), 'device_cache.db');
    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('CREATE TABLE info(key TEXT PRIMARY KEY, value TEXT)');
      },
    );
  }

  /// Returns a persistent device ID that never changes
  /// across OS updates or restarts.
  static Future<String?> getPersistentDeviceId() async {
    // Random app-generated id stored in sqflite — platform-independent, so
    // iOS uses the exact same mechanism as Android.
    if (!Platform.isAndroid && !Platform.isIOS) return null;

    try {
      final db = await database;

      // 1. Check if ID already exists
      final result = await db.query(
        'info',
        where: 'key = ?',
        whereArgs: ['persistent_device_id'],
      );

      if (result.isNotEmpty) {
        return result.first['value'] as String;
      }

      // 2. Generate ID only once
      final random = Random.secure();
      final id =
          '${DateTime.now().millisecondsSinceEpoch}'
          '_${random.nextInt(1 << 32)}'
          '_${random.nextInt(1 << 32)}';

      // 3. Store permanently
      await db.insert('info', {
        'key': 'persistent_device_id',
        'value': id,
      }, conflictAlgorithm: ConflictAlgorithm.replace);

      return id;
    } catch (e) {
      print('Database error: $e');
      return null;
    }
  }
}
