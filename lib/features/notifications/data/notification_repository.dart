import 'package:dio/dio.dart';

import 'package:pds_app/core/network/api_client.dart';
import 'package:pds_app/core/network/error_mapper.dart';

import '../models/notification_item.dart';

class NotificationInboxPage {
  NotificationInboxPage({required this.content, required this.totalPages});

  final List<NotificationItem> content;
  final int totalPages;
}

class NotificationRepository {
  NotificationRepository(this._api);

  final ApiClient _api;

  /// GET /v1/m/notifications — caller's own inbox, newest first.
  Future<NotificationInboxPage> getInbox({int page = 0, int size = 20}) async {
    try {
      final response = await _api.dio.get(
        _api.m('/notifications'),
        queryParameters: {'page': page, 'size': size},
      );
      final data = response.data;
      final rawContent = (data['content'] as List?) ?? const [];
      return NotificationInboxPage(
        content: rawContent
            .whereType<Map<String, dynamic>>()
            .map(NotificationItem.fromJson)
            .toList(),
        totalPages: (data['totalPages'] as num?)?.toInt() ?? 0,
      );
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }

  /// GET /v1/m/notifications/unread-count
  Future<int> getUnreadCount() async {
    try {
      final response = await _api.dio.get(_api.m('/notifications/unread-count'));
      final data = response.data;
      if (data is num) return data.toInt();
      return int.tryParse(data.toString()) ?? 0;
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }

  /// POST /v1/m/notifications/{id}/read
  Future<void> markRead(int id) async {
    try {
      await _api.dio.post(_api.m('/notifications/$id/read'));
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }
}
