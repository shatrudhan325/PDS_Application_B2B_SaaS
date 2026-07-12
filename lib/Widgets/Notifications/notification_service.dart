import 'package:pds_app/core/apiConfig/config.dart';
import 'package:pds_app/features/authentication/services/dio_client.dart';
import 'notification_model.dart';

class NotificationPage {
  final List<NotificationItem> content;
  final int totalElements;
  final int totalPages;

  NotificationPage({
    required this.content,
    required this.totalElements,
    required this.totalPages,
  });
}

class NotificationService {
  /// GET /m/notifications â€“ caller's own inbox, newest first.
  Future<NotificationPage> getInbox({int page = 0, int size = 20}) async {
    final response = await DioClient().dio.get(
      '${ApiConfig.baseUrl}/notifications',
      queryParameters: {'page': page, 'size': size},
    );

    final data = response.data;
    final List<dynamic> rawContent = (data['content'] as List?) ?? [];

    return NotificationPage(
      content: rawContent
          .map((e) => NotificationItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      totalElements: (data['totalElements'] as num?)?.toInt() ?? 0,
      totalPages: (data['totalPages'] as num?)?.toInt() ?? 0,
    );
  }

  /// GET /m/notifications/unread-count
  Future<int> getUnreadCount() async {
    final response = await DioClient().dio.get(
      '${ApiConfig.baseUrl}/notifications/unread-count',
    );
    final data = response.data;
    if (data is int) return data;
    if (data is num) return data.toInt();
    return int.tryParse(data.toString()) ?? 0;
  }

  /// POST /m/notifications/{id}/read
  Future<void> markRead(int id) async {
    await DioClient().dio.post('${ApiConfig.baseUrl}/notifications/$id/read');
  }
}
