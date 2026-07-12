import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:pds_app/Widgets/Leave_Screen&Login/Leave_Approval_Screen.dart';
import 'package:pds_app/Widgets/Leave_Screen&Login/Leave_Status.dart';
import 'notification_controller.dart';
import 'notification_model.dart';

class NotificationScreen extends StatelessWidget {
  NotificationScreen({super.key});

  final NotificationController controller = Get.isRegistered<NotificationController>()
      ? Get.find<NotificationController>()
      : Get.put(NotificationController());

  static const Color kBlue = Color(0xFF1A57D8);

  @override
  Widget build(BuildContext context) {
    controller.loadInbox();

    return Scaffold(
      backgroundColor: const Color(0xFFF4F5F9),
      appBar: AppBar(
        title: const Text('Notifications'),
        backgroundColor: kBlue,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Obx(() {
        if (controller.isLoading.value && controller.notifications.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }

        if (controller.hasError.value && controller.notifications.isEmpty) {
          return _MessageState(
            icon: Icons.error_outline,
            message: "Couldn't load notifications.",
            onRetry: controller.loadInbox,
          );
        }

        if (controller.notifications.isEmpty) {
          return _MessageState(
            icon: Icons.notifications_none_rounded,
            message: 'No notifications yet.',
            onRetry: controller.loadInbox,
          );
        }

        return RefreshIndicator(
          onRefresh: () async {
            await controller.loadInbox();
            await controller.refreshUnreadCount();
          },
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: controller.notifications.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final item = controller.notifications[index];
              return _NotificationTile(
                item: item,
                onTap: () => _openTarget(item),
              );
            },
          ),
        );
      }),
    );
  }

  void _openTarget(NotificationItem item) {
    controller.markAsRead(item.id);
    if (item.referenceType != 'LEAVE_REQUEST') return;

    final type = item.type.toUpperCase();
    if (type.contains('APPROVED') || type.contains('REJECTED')) {
      // Decision about MY leave — show my own leave history.
      Get.to(() => MyLeavesScreen());
    } else {
      // Someone requested leave and I'm the approver — open approvals,
      // highlighting the request this notification is about.
      Get.to(() => LeaveApprovalScreen(highlightLeaveId: item.referenceId));
    }
  }
}

class _NotificationTile extends StatelessWidget {
  final NotificationItem item;
  final VoidCallback onTap;

  const _NotificationTile({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        color: item.read ? Colors.transparent : const Color(0xFFEAF0FF),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              margin: const EdgeInsets.only(top: 6, right: 12),
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: item.read
                    ? Colors.transparent
                    : NotificationScreen.kBlue,
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title.isNotEmpty ? item.title : item.type,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: item.read
                          ? FontWeight.w500
                          : FontWeight.w700,
                      color: const Color(0xFF222222),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.body,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF666666),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    DateFormat('MMM d, y Â· h:mm a').format(item.createdAt),
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF9AA0A6),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MessageState extends StatelessWidget {
  final IconData icon;
  final String message;
  final VoidCallback onRetry;

  const _MessageState({
    required this.icon,
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 48, color: const Color(0xFFBDBDBD)),
          const SizedBox(height: 12),
          Text(message, style: const TextStyle(color: Color(0xFF666666))),
          const SizedBox(height: 12),
          TextButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}
