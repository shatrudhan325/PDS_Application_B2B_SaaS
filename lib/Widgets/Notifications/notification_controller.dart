import 'dart:async';

import 'package:get/get.dart';
import 'notification_model.dart';
import 'notification_service.dart';

class NotificationController extends GetxController {
  final NotificationService _service = NotificationService();

  final RxList<NotificationItem> notifications = <NotificationItem>[].obs;
  final RxInt unreadCount = 0.obs;
  final RxBool isLoading = false.obs;
  final RxBool hasError = false.obs;

  Timer? _pollTimer;

  Future<void> refreshUnreadCount() async {
    try {
      unreadCount.value = await _service.getUnreadCount();
    } catch (e) {
      // Keep last known count on transient failures.
      print('Failed to refresh unread notification count: $e');
    }
  }

  Future<void> loadInbox() async {
    isLoading.value = true;
    hasError.value = false;
    try {
      final page = await _service.getInbox();
      notifications.assignAll(page.content);
    } catch (e) {
      hasError.value = true;
      print('Failed to load notifications: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> markAsRead(int id) async {
    final index = notifications.indexWhere((n) => n.id == id);
    if (index == -1 || notifications[index].read) return;

    notifications[index] = notifications[index].copyWith(read: true);
    if (unreadCount.value > 0) unreadCount.value--;

    try {
      await _service.markRead(id);
    } catch (e) {
      print('Failed to mark notification $id as read: $e');
    }
  }

  void startPolling({Duration interval = const Duration(seconds: 30)}) {
    _pollTimer?.cancel();
    refreshUnreadCount();
    _pollTimer = Timer.periodic(interval, (_) => refreshUnreadCount());
  }

  @override
  void onInit() {
    super.onInit();
    startPolling();
  }

  @override
  void onClose() {
    _pollTimer?.cancel();
    super.onClose();
  }
}
