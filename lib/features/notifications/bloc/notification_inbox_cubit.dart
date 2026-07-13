import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:pds_app/core/network/api_exception.dart';

import '../data/notification_repository.dart';
import '../models/notification_item.dart';
import 'unread_count_cubit.dart';

class NotificationInboxState extends Equatable {
  const NotificationInboxState({
    this.notifications = const [],
    this.loading = false,
    this.error = false,
  });

  final List<NotificationItem> notifications;
  final bool loading;
  final bool error;

  NotificationInboxState copyWith({
    List<NotificationItem>? notifications,
    bool? loading,
    bool? error,
  }) {
    return NotificationInboxState(
      notifications: notifications ?? this.notifications,
      loading: loading ?? this.loading,
      error: error ?? this.error,
    );
  }

  @override
  List<Object?> get props => [notifications, loading, error];
}

class NotificationInboxCubit extends Cubit<NotificationInboxState> {
  NotificationInboxCubit(this._repository)
      : super(const NotificationInboxState()) {
    load();
  }

  final NotificationRepository _repository;

  Future<void> load() async {
    emit(state.copyWith(loading: true, error: false));
    try {
      final page = await _repository.getInbox();
      emit(state.copyWith(notifications: page.content, loading: false));
    } on ApiException {
      emit(state.copyWith(loading: false, error: true));
    }
  }

  Future<void> markAsRead(int id) async {
    final index = state.notifications.indexWhere((n) => n.id == id);
    if (index == -1 || state.notifications[index].read) return;

    final updated = [...state.notifications];
    updated[index] = updated[index].copyWith(read: true);
    emit(state.copyWith(notifications: updated));

    try {
      await _repository.markRead(id);
    } on ApiException {
      // Matches legacy behavior: a failed markRead doesn't roll back the
      // optimistic UI update or surface an error — it's a low-stakes action.
    }
    UnreadCountCubit.instance?.refresh();
  }

  Future<void> refresh() async {
    await load();
    UnreadCountCubit.instance?.refresh();
  }
}
