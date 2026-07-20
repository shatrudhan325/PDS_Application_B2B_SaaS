import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:get/get.dart';
import 'package:pds_app/core/network/api_client.dart';
import 'package:pds_app/features/leave/presentation/leave_approval_page.dart';
import 'package:pds_app/features/leave/presentation/my_leaves_page.dart';
import 'package:pds_app/features/notifications/bloc/unread_count_cubit.dart';
import 'package:pds_app/features/notifications/presentation/notifications_page.dart';

import 'local_notification_service.dart';

/// Must be a top-level function so the background isolate can invoke it.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Runs in its own isolate, so Firebase must be initialized here too.
  await Firebase.initializeApp();
  // Notification-payload messages are shown in the system tray automatically
  // while the app is backgrounded; the backend inbox is the source of truth,
  // so there is nothing to persist here.
}

class PushNotificationService {
  PushNotificationService._();
  static final PushNotificationService instance = PushNotificationService._();

  /// Set once from AppDependencies.create() so token register/unregister
  /// go through the single app-wide Dio stack (auth + refresh interceptor).
  ApiClient? _api;
  void configure(ApiClient api) => _api = api;

  StreamSubscription<String>? _tokenRefreshSub;
  StreamSubscription<RemoteMessage>? _foregroundSub;
  StreamSubscription<RemoteMessage>? _openedAppSub;

  /// Call once at app startup, before runApp.
  static Future<void> initFirebase() async {
    await Firebase.initializeApp();
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  }

  /// Call after a successful login — POST /notifications/token needs a
  /// Bearer token, so registering earlier would 401.
  Future<void> registerDevice() async {
    final settings = await FirebaseMessaging.instance.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    if (settings.authorizationStatus == AuthorizationStatus.denied) return;

    final token = await FirebaseMessaging.instance.getToken();
    if (token != null) await _sendToken(token);

    // Heads-up banner support (foreground on Android needs a local
    // notification; iOS is covered by presentation options set in init).
    await LocalNotificationService.instance.init(onTap: _routeFromData);

    _tokenRefreshSub?.cancel();
    _tokenRefreshSub =
        FirebaseMessaging.instance.onTokenRefresh.listen(_sendToken);

    _foregroundSub?.cancel();
    _foregroundSub = FirebaseMessaging.onMessage.listen((message) {
      // A push arrived while the app is open: show a banner and update
      // the bell badge.
      LocalNotificationService.instance.showFromMessage(message);
      UnreadCountCubit.instance?.refresh();
    });

    _openedAppSub?.cancel();
    _openedAppSub = FirebaseMessaging.onMessageOpenedApp.listen(_handleTap);

    // App was launched by tapping a notification while terminated. This runs
    // after login (registerDevice is post-login), so navigation is safe.
    final initial = await FirebaseMessaging.instance.getInitialMessage();
    if (initial != null) _handleTap(initial);
  }

  void _handleTap(RemoteMessage message) => _routeFromData(message.data);

  /// Shared routing for system-tray taps AND in-app banner taps — both
  /// deliver the same FCM data payload.
  void _routeFromData(Map<String, dynamic> data) {
    if (data['referenceType'] == 'LEAVE_REQUEST') {
      final type = (data['type'] ?? '').toString().toUpperCase();
      if (type.contains('APPROVED') || type.contains('REJECTED')) {
        // Decision about MY leave — show my own leave history.
        Get.to(() => MyLeavesPage());
      } else {
        // A leave request I should review — open approvals on that request.
        final refId = int.tryParse('${data['referenceId']}');
        Get.to(() => LeaveApprovalPage(highlightLeaveId: refId));
      }
    } else {
      Get.to(() => const NotificationsPage());
    }
  }

  Future<void> _sendToken(String token) async {
    final api = _api;
    if (api == null) return;
    try {
      await api.dio.post(
        api.m('/notifications/token'),
        data: {'token': token, 'platform': 'ANDROID'},
      );
    } catch (e) {
      // Push registration must never block login.
      print('FCM token registration failed: $e');
    }
  }

  /// Call BEFORE clearing auth tokens on logout — the DELETE needs a valid
  /// Bearer token. Backend only removes the token if it belongs to the caller.
  Future<void> unregisterDevice() async {
    _tokenRefreshSub?.cancel();
    _foregroundSub?.cancel();
    _openedAppSub?.cancel();
    final api = _api;
    if (api == null) return;
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null) {
        await api.dio.delete(
          api.m('/notifications/token'),
          queryParameters: {'token': token},
        );
      }
    } catch (e) {
      print('FCM token unregistration failed: $e');
    }
  }
}
