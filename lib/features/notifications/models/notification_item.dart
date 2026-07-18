import 'package:equatable/equatable.dart';

/// One row from GET /v1/m/notifications.
class NotificationItem extends Equatable {
  const NotificationItem({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.read,
    required this.createdAt,
    this.referenceType,
    this.referenceId,
  });

  final int id;
  final String type;
  final String title;
  final String body;
  final String? referenceType;
  final int? referenceId;
  final bool read;
  final DateTime createdAt;

  factory NotificationItem.fromJson(Map<String, dynamic> json) {
    return NotificationItem(
      id: json['id'] as int,
      type: json['type']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      body: json['body']?.toString() ?? '',
      referenceType: json['referenceType']?.toString(),
      referenceId: json['referenceId'] as int?,
      read: json['read'] == true,
      createdAt: _parseCreatedAt(json['createdAt']),
    );
  }

  /// The backend sends timezone-naive timestamps (no `Z`/offset) that are
  /// actually UTC. `DateTime.parse` treats a naive string as already-local,
  /// so without this the UI shows the raw UTC clock digits instead of the
  /// correct local time.
  static DateTime _parseCreatedAt(dynamic value) {
    final raw = value?.toString() ?? '';
    if (raw.isEmpty) return DateTime.now();
    final hasOffset = raw.endsWith('Z') || RegExp(r'[+-]\d{2}:?\d{2}$').hasMatch(raw);
    return DateTime.tryParse(hasOffset ? raw : '${raw}Z')?.toLocal() ??
        DateTime.now();
  }

  NotificationItem copyWith({bool? read}) {
    return NotificationItem(
      id: id,
      type: type,
      title: title,
      body: body,
      referenceType: referenceType,
      referenceId: referenceId,
      read: read ?? this.read,
      createdAt: createdAt,
    );
  }

  @override
  List<Object?> get props =>
      [id, type, title, body, referenceType, referenceId, read, createdAt];
}
