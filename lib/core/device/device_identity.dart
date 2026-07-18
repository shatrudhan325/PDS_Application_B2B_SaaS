import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sim_card_code/sim_card_code.dart';

import '../Services/Android_id_get.dart';
import '../config/env.dart';

/// Everything the backend's device-binding login needs, in one place.
///
/// The persistent device id is generated once and stored in sqlite
/// (PersistentDeviceIdService) — the server binds the user to it on first
/// login, so it must NEVER be regenerated or wiped on logout.
class DeviceIdentity {
  PackageInfo? _packageInfo;

  /// Sent as `buildNumber` in the login body (historical field name).
  Future<String?> persistentDeviceId() =>
      PersistentDeviceIdService.getPersistentDeviceId();

  /// Sent as `applicationVersion`. Real version from PackageInfo, with a
  /// dart-define escape hatch if the backend min-version gate lags behind.
  Future<String> appVersion() async {
    if (AppEnv.appVersionOverride.isNotEmpty) {
      return AppEnv.appVersionOverride;
    }
    _packageInfo ??= await PackageInfo.fromPlatform();
    return _packageInfo!.version;
  }

  static String cleanMobileNumber(String number) {
    final cleaned = number.replaceAll(RegExp(r'[^0-9]'), '');
    if (cleaned.length > 10) {
      return cleaned.substring(cleaned.length - 10);
    }
    return cleaned;
  }

  /// First SIM phone number, cached in prefs (device-scoped — survives
  /// logout on purpose). Sent as `phoneNumber` in the login body; the
  /// server binds it on first login.
  Future<String?> simPhoneNumber() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final cached = prefs.getString('sim_phone_number');
      if (cached != null && cached.isNotEmpty) return cached;

      // iOS never exposes the SIM phone number to apps (OS restriction, not
      // a plugin gap) — login sends phoneNumber: null on this platform.
      if (!Platform.isAndroid) return null;

      var status = await Permission.phone.status;
      if (!status.isGranted) {
        status = await Permission.phone.request();
        if (!status.isGranted) return null;
      }

      final bool hasSim = await SimCardManager.hasSimCard;
      if (!hasSim) return null;

      try {
        final List<SimCardInfo> allSimInfo = await SimCardManager.allSimInfo
            .timeout(const Duration(seconds: 2),
                onTimeout: () => <SimCardInfo>[]);
        for (final sim in allSimInfo) {
          final String? num = sim.phoneNumber?.trim();
          if (num != null && num.isNotEmpty) {
            final cleaned = cleanMobileNumber(num);
            await prefs.setString('sim_phone_number', cleaned);
            return cleaned;
          }
        }
      } catch (e) {
        debugPrint('Error reading allSimInfo: $e');
      }

      try {
        final SimCardInfo? basic = await SimCardManager.basicSimInfo
            .timeout(const Duration(seconds: 2), onTimeout: () => null);
        final String? num = basic?.phoneNumber?.trim();
        if (num != null && num.isNotEmpty) {
          final cleaned = cleanMobileNumber(num);
          await prefs.setString('sim_phone_number', cleaned);
          return cleaned;
        }
      } catch (e) {
        debugPrint('Error reading basicSimInfo: $e');
      }
    } catch (e) {
      debugPrint('Error in simPhoneNumber: $e');
    }
    return null;
  }
}
