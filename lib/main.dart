import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:newrelic_mobile/config.dart';
import 'package:newrelic_mobile/newrelic_mobile.dart';

import 'package:pds_app/Widgets/Notifications/push_notification_service.dart';
import 'package:pds_app/app/app.dart';
import 'package:pds_app/app/di.dart';
import 'package:pds_app/core/storage/legacy_token_migration.dart';
import 'package:pds_app/core/theme/pds_theme_controller.dart';

const String _newRelicAppToken =
    'AA552c86609826a9005e97b489154cf7d98e6bfd98-NRMA';

void main() async {
  final config = Config(
    accessToken: _newRelicAppToken,
    analyticsEventEnabled: true,
    networkErrorRequestEnabled: true,
    networkRequestEnabled: true,
    crashReportingEnabled: true,
    interactionTracingEnabled: true,
    httpResponseBodyCaptureEnabled: true,
    loggingEnabled: true,
    webViewInstrumentation: true,
    printStatementAsEventsEnabled: true,
    httpInstrumentationEnabled: true,
    distributedTracingEnabled: true,
  );

  runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();
    try {
      await PushNotificationService.initFirebase();
    } catch (e) {
      // iOS can boot before Firebase iOS setup (GoogleService-Info.plist +
      // APNs) is done — push simply stays off. Android keeps failing loudly.
      if (!Platform.isIOS) rethrow;
      debugPrint('Firebase init skipped on iOS: $e');
    }
    FlutterError.onError = NewrelicMobile.onError;
    await NewrelicMobile.instance.startAgent(config);

    // One-time: moves tokens from plaintext SharedPreferences into secure
    // storage so an upgrade-in-place keeps the user logged in.
    await LegacyTokenMigration.run();
    await PdsThemeController.instance.load();

    runApp(App(deps: AppDependencies.create()));
  }, (Object error, StackTrace stackTrace) {
    NewrelicMobile.instance.recordError(error, stackTrace);
  });
}
