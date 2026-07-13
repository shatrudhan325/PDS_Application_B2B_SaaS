// UNUSED — commented out 2026-07-13, no remaining imports anywhere in the app.
// Superseded during the GetX -> flutter_bloc re-architecture. Safe to delete;
// kept here (disabled) for reference. See MEMORY.md / pds-app-rearchitecture notes.
/*
import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:jwt_decoder/jwt_decoder.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:pds_app/core/Services/Android_id_get.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sim_card_code/sim_card_code.dart';
import 'package:pds_app/core/apiConfig/config.dart';
import 'package:pds_app/Widgets/Notifications/push_notification_service.dart';
import 'dio_client.dart';
import 'token_store.dart';

class AuthService {
  static PackageInfo? _packageInfo;
  static Future<void> _loadPackageInfo() async {
    if (_packageInfo == null) {
      _packageInfo = await PackageInfo.fromPlatform();
    }
  }

  static String cleanMobileNumber(String number) {
    final cleaned = number.replaceAll(RegExp(r'[^0-9]'), '');
    if (cleaned.length > 10) {
      return cleaned.substring(cleaned.length - 10);
    }
    return cleaned;
  }

  static Future<String?> _getFirstSimMobileNumber() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // 1) Try cached SIM number first (fast path)
      final cached = prefs.getString('sim_phone_number');
      if (cached != null && cached.isNotEmpty) {
        print('Using cached SIM phone: $cached');
        return cached;
      }

      if (!Platform.isAndroid && !Platform.isIOS) return null;

      if (Platform.isAndroid) {
        var status = await Permission.phone.status;
        if (!status.isGranted) {
          status = await Permission.phone.request();
          if (!status.isGranted) {
            print('Phone permission not granted.');
            return null;
          }
        }
      }

      final bool hasSim = await SimCardManager.hasSimCard;
      if (!hasSim) {
        print('No SIM card detected.');
        return null;
      }

      // 2) Try dual SIM info with timeout
      try {
        final List<SimCardInfo> allSimInfo = await SimCardManager.allSimInfo
            .timeout(
              const Duration(seconds: 2),
              onTimeout: () {
                print('allSimInfo timeout');
                return <SimCardInfo>[];
              },
            );

        if (allSimInfo.isNotEmpty) {
          for (final sim in allSimInfo) {
            final String? num = sim.phoneNumber?.trim();
            if (num != null && num.isNotEmpty) {
              final cleaned = cleanMobileNumber(num);
              print('Using phone number from allSimInfo: $cleaned');
              await prefs.setString('sim_phone_number', cleaned);
              return cleaned;
            }
          }
        }
      } catch (e) {
        print('Error reading allSimInfo: $e');
      }

      // 3) Fallback: basic SIM info with timeout
      try {
        final SimCardInfo? basic = await SimCardManager.basicSimInfo.timeout(
          const Duration(seconds: 2),
          onTimeout: () {
            print('basicSimInfo timeout');
            return null;
          },
        );

        final String? num = basic?.phoneNumber?.trim();
        if (num != null && num.isNotEmpty) {
          final cleaned = cleanMobileNumber(num);
          print('Using phone number from basicSimInfo: $cleaned');
          await prefs.setString('sim_phone_number', cleaned);
          return cleaned;
        }
      } catch (e) {
        print('Error reading basicSimInfo: $e');
      }
    } catch (e) {
      print('Error in _getFirstSimMobileNumber: $e');
    }

    return null;
  }

  static Future<Map<String, dynamic>?> login(
    String username,
    String password,
  ) async {
    // Run independent tasks in parallel
    final simFuture = _getFirstSimMobileNumber();
    //final osBuildFuture = AndroidOsBuildNumberService.getOsBuildNumber();
    final deviceIdFuture = PersistentDeviceIdService.getPersistentDeviceId();

    final pkgFuture = _loadPackageInfo();

    await pkgFuture; // just ensures _packageInfo is ready
    final String? firstSimMobile = await simFuture;
    //final String? osBuildNumber = await osBuildFuture;
    final String? persistentDeviceId = await deviceIdFuture;

    try {
      final Map<String, dynamic> body = {
        'username': username.trim(),
        'password': password.trim(),
        'phoneNumber': firstSimMobile ?? '',
        'buildNumber': persistentDeviceId ?? '',
        'applicationVersion': '1.0.1',
      };

      print('Login request body: $body');

      final dio = DioClient().dio;

      // Add timeout to the login API call
      final response = await dio
          .post('${ApiConfig.baseUrl}/auth/login', data: body)
          .timeout(const Duration(seconds: 10));

      print('Login response: ${response.statusCode} ${response.data}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = response.data as Map<String, dynamic>;
        final token = data['accessToken'] as String?;
        final refresh = data['refreshToken'] as String?;

        if (token != null && token.isNotEmpty) {
          await TokenStorage.saveAccessToken(token);

          if (refresh != null && refresh.isNotEmpty) {
            await TokenStorage.saveRefreshToken(refresh);
          }
        }
        return data;
      } else {
        print('Login failed: ${response.statusCode} ${response.data}');
        String errorMessage = 'Invalid credentials or Invalid Device ID.';
        try {
          final errorData = response.data;
          if (errorData is Map &&
              (errorData['message'] != null || errorData['error'] != null)) {
            errorMessage =
                errorData['message'] ?? errorData['error'] ?? errorMessage;
          } else if (errorData is String) {
            errorMessage = errorData;
          }
        } catch (_) {}
        return {'error': errorMessage};
      }
    } on DioException catch (e) {
      print('DioException during login: ${e.message}');
      String errMsg = 'Cannot connect to the server.';
      if (e.response != null) {
        try {
          final d = e.response!.data;
          if (d is Map && d['message'] != null) {
            errMsg = d['message'];
          } else if (d is String) {
            errMsg = d;
          }
        } catch (_) {}
      }
      return {'error': errMsg};
    } on TimeoutException catch (_) {
      print('Login request timed out');
      return {'error': 'Login timed out. Please try again.'};
    } catch (e) {
      print('Error during login: $e');
      return {'error': 'Invalid credentials or Invalid Device ID'};
    }
  }

  static Future<String?> getToken() async {
    return await TokenStorage.getAccessToken();
  }

  static Future<bool> isLoggedIn() async {
    final token = await getToken();
    if (token == null) return false;
    return !JwtDecoder.isExpired(token);
  }

  static Future<void> saveToken(String token) async {
    await TokenStorage.saveAccessToken(token);
  }

  static Future<void> logout() async {
    // Needs the Bearer token, so it must run before clearAll().
    await PushNotificationService.instance.unregisterDevice();
    await TokenStorage.clearAll();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('android_id');
    await prefs.remove('sim_phone_number');
  }
}

String? extractRole(String token) {
  try {
    final decoded = JwtDecoder.decode(token);
    final role = decoded["roles"];
    if (role is String) return role;
    return null;
  } catch (e) {
    print("Role decode error: $e");
    return null;
  }
}

// //Upper wala build ho gya hai
// //niche wala only intersepter check
// import 'dart:async';
// import 'dart:io';
// import 'package:dio/dio.dart';
// import 'package:jwt_decoder/jwt_decoder.dart';
// import 'package:package_info_plus/package_info_plus.dart';
// import 'package:permission_handler/permission_handler.dart';
// import 'package:shared_preferences/shared_preferences.dart';
// import 'package:sim_card_code/sim_card_code.dart';
// import 'package:pds_app/core/apiConfig/config.dart';
// import 'package:pds_app/core/Services/Android_id_get.dart';
// import 'dio_client.dart';
// import 'token_store.dart';

// class AuthService {
//   static PackageInfo? _packageInfo;

//   static Future<void> _loadPackageInfo() async {
//     _packageInfo ??= await PackageInfo.fromPlatform();
//   }

//   static String cleanMobileNumber(String number) {
//     final cleaned = number.replaceAll(RegExp(r'[^0-9]'), '');
//     return cleaned.length > 10
//         ? cleaned.substring(cleaned.length - 10)
//         : cleaned;
//   }

//   static Future<String?> _getFirstSimMobileNumber() async {
//     try {
//       final prefs = await SharedPreferences.getInstance();
//       final cached = prefs.getString('sim_phone_number');
//       if (cached != null) return cached;

//       if (Platform.isAndroid && !(await Permission.phone.request().isGranted))
//         return null;
//       if (!(await SimCardManager.hasSimCard)) return null;

//       final allSimInfo = await SimCardManager.allSimInfo.timeout(
//         const Duration(seconds: 2),
//         onTimeout: () => [],
//       );
//       for (final sim in allSimInfo) {
//         if (sim.phoneNumber?.isNotEmpty ?? false) {
//           final cleaned = cleanMobileNumber(sim.phoneNumber!);
//           await prefs.setString('sim_phone_number', cleaned);
//           return cleaned;
//         }
//       }
//     } catch (e) {
//       print('SIM Error: $e');
//     }
//     return null;
//   }

//   static Future<Map<String, dynamic>?> login(
//     String username,
//     String password,
//   ) async {
//     final simFuture = _getFirstSimMobileNumber();
//     final osBuildFuture = AndroidOsBuildNumberService.getOsBuildNumber();
//     await _loadPackageInfo();

//     final body = {
//       'username': username.trim(),
//       'password': password.trim(),
//       'phoneNumber': (await simFuture) ?? '',
//       'buildNumber': (await osBuildFuture) ?? '',
//       'applicationVersion': "1.1",
//     };

//     try {
//       final response = await DioClient().dio.post(
//         '${ApiConfig.baseUrl}/auth/login',
//         data: body,
//       );
//       print(response.statusCode);
//       print('Res: ${response.data}');

//       if (response.statusCode == 200 || response.statusCode == 201) {
//         final data = response.data;
//         if (data['accessToken'] != null) {
//           await TokenStorage.saveAccessToken(
//             data['accessToken'],
//           ); // Reflected change
//           if (data['refreshToken'] != null)
//             await TokenStorage.saveRefreshToken(data['refreshToken']);
//         }
//         return data;
//       }

//       return {'error': 'Invalid credentials'};
//     } on DioException catch (e) {
//       return {'error': e.response?.data['message'] ?? 'Connection error'};
//     } catch (e) {
//       print(e);
//     }
//   }

//   static Future<bool> isLoggedIn() async {
//     final token = await TokenStorage.getAccessToken(); // Reflected change
//     return token != null && !JwtDecoder.isExpired(token);
//   }

//   static Future<void> logout() async {
//     await TokenStorage.clearAll(); // Reflected change
//     final prefs = await SharedPreferences.getInstance();
//     await prefs.remove('sim_phone_number');
//   }
// }
*/
