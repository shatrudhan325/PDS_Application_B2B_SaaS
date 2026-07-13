import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/notification_repository.dart';

/// Shared unread-notification count for the dashboard bell badge.
/// Event-driven only: refreshed on startup, on incoming FCM pushes
/// (PushNotificationService's foreground listener), and after inbox
/// actions (NotificationInboxCubit) — no server polling.
///
/// Exposes a static [instance] back-pointer so non-widget code (the FCM
/// foreground-message handler in PushNotificationService, which runs
/// outside the widget tree) can trigger a refresh — the same singleton-
/// access pattern already used by TokenStore.instance / PushNotificationService
/// .instance elsewhere in this app, kept here to avoid a GetX dependency.
class UnreadCountCubit extends Cubit<int> {
  UnreadCountCubit(this._repository) : super(0) {
    instance = this;
    refresh();
  }

  static UnreadCountCubit? instance;

  final NotificationRepository _repository;

  Future<void> refresh() async {
    try {
      emit(await _repository.getUnreadCount());
    } catch (_) {
      // Keep last known count on transient failures.
    }
  }

  @override
  Future<void> close() {
    if (identical(instance, this)) instance = null;
    return super.close();
  }
}
