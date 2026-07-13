import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import 'package:pds_app/core/network/api_client.dart';
import 'package:pds_app/core/ui/ui.dart';
import 'package:pds_app/features/leave/presentation/leave_approval_page.dart';
import 'package:pds_app/features/leave/presentation/my_leaves_page.dart';

import '../bloc/notification_inbox_cubit.dart';
import '../data/notification_repository.dart';
import '../models/notification_item.dart';

/// Notification inbox — migrated from the legacy GetX screen. Same tap
/// routing: a decision about MY leave opens My Leaves, a leave I should
/// review opens Leave Approvals highlighted on that request.
class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (ctx) =>
          NotificationInboxCubit(NotificationRepository(ctx.read<ApiClient>())),
      child: const _NotificationsView(),
    );
  }
}

class _NotificationsView extends StatelessWidget {
  const _NotificationsView();

  void _openTarget(BuildContext context, NotificationItem item) {
    context.read<NotificationInboxCubit>().markAsRead(item.id);
    if (item.referenceType != 'LEAVE_REQUEST') return;

    final type = item.type.toUpperCase();
    if (type.contains('APPROVED') || type.contains('REJECTED')) {
      // Decision about MY leave — show my own leave history.
      Get.to(() => const MyLeavesPage());
    } else {
      // A leave request I should review — open approvals on that request.
      Get.to(() => LeaveApprovalPage(highlightLeaveId: item.referenceId));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: BlocBuilder<NotificationInboxCubit, NotificationInboxState>(
        builder: (context, state) {
          if (state.loading && state.notifications.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.error && state.notifications.isEmpty) {
            return PdsEmptyState(
              icon: Icons.error_outline,
              title: 'Could not load',
              message: "Couldn't load notifications.",
              primaryAction: PdsButton(
                label: 'Retry',
                variant: PdsButtonVariant.outline,
                onPressed: () => context.read<NotificationInboxCubit>().load(),
              ),
            );
          }
          if (state.notifications.isEmpty) {
            return PdsEmptyState(
              icon: Icons.notifications_none_rounded,
              title: 'No notifications',
              message: 'No notifications yet.',
              primaryAction: PdsButton(
                label: 'Refresh',
                variant: PdsButtonVariant.outline,
                onPressed: () => context.read<NotificationInboxCubit>().load(),
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: () => context.read<NotificationInboxCubit>().refresh(),
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(vertical: PdsSpacing.sm),
              itemCount: state.notifications.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final item = state.notifications[index];
                return _NotificationTile(
                  item: item,
                  onTap: () => _openTarget(context, item),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.item, required this.onTap});

  final NotificationItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        color: item.read ? Colors.transparent : PdsColors.accentSoft,
        padding: const EdgeInsets.symmetric(
          horizontal: PdsSpacing.lg,
          vertical: PdsSpacing.md + 2,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              margin: const EdgeInsets.only(top: 6, right: PdsSpacing.md),
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: item.read ? Colors.transparent : PdsColors.accent,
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
                      fontWeight: item.read ? FontWeight.w500 : FontWeight.w700,
                      color: PdsColors.foreground,
                    ),
                  ),
                  const SizedBox(height: PdsSpacing.xs),
                  Text(item.body, style: PdsType.small),
                  const SizedBox(height: PdsSpacing.xs + 2),
                  Text(
                    DateFormat('MMM d, y · h:mm a').format(item.createdAt),
                    style: PdsType.muted.copyWith(fontSize: 11),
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
