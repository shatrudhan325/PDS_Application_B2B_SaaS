import 'dart:convert';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Shows heads-up notification banners.
///
/// FCM only shows system banners on its own while the app is backgrounded
/// or terminated — when the app is in the FOREGROUND nothing appears. This
/// service fills that gap: [showFromMessage] renders the arriving push as a
/// local heads-up banner, and the high-importance channel it creates is also
/// declared as FCM's default channel in AndroidManifest so background pushes
/// pop as banners too (instead of landing silently in the tray).
class LocalNotificationService {
  LocalNotificationService._();
  static final LocalNotificationService instance =
      LocalNotificationService._();

  static const _channelId = 'pds_high_importance';

  static const AndroidNotificationChannel _channel =
      AndroidNotificationChannel(
    _channelId,
    'PDS Notifications',
    description: 'Leave requests, approvals and other PDS alerts',
    importance: Importance.max,
  );

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  /// [onTap] receives the notification's data payload when the user taps
  /// the banner (same shape as RemoteMessage.data).
  Future<void> init({
    required void Function(Map<String, dynamic> data) onTap,
  }) async {
    if (_initialized) return;

    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          // Permission is requested by FirebaseMessaging.requestPermission.
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (response) {
        final payload = response.payload;
        if (payload == null || payload.isEmpty) {
          onTap(const {});
          return;
        }
        try {
          onTap(Map<String, dynamic>.from(jsonDecode(payload) as Map));
        } catch (e) {
          debugPrint('Banner payload parse failed: $e');
          onTap(const {});
        }
      },
    );

    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(_channel);

    // iOS: let FCM itself present banners while the app is foregrounded —
    // no local notification needed there.
    await FirebaseMessaging.instance.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    _initialized = true;
  }

  /// Renders a foreground FCM message as a heads-up banner (Android).
  /// On iOS the presentation options above already show it — skip to avoid
  /// a duplicate.
  Future<void> showFromMessage(RemoteMessage message) async {
    if (!_initialized) return;
    if (defaultTargetPlatform == TargetPlatform.iOS) return;

    final title = message.notification?.title ??
        message.data['title']?.toString() ??
        'PDS Trinetra';
    final body = message.notification?.body ??
        message.data['body']?.toString() ??
        '';
    if (body.isEmpty && message.notification == null) return;

    await _plugin.show(
      // Stable-ish id per message so duplicates collapse.
      id: message.messageId?.hashCode ??
          DateTime.now().millisecondsSinceEpoch,
      title: title,
      body: body,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          'PDS Notifications',
          channelDescription: 'Leave requests, approvals and other PDS alerts',
          importance: Importance.max,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
      ),
      payload: jsonEncode(message.data),
    );
  }
}
