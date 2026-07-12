class NotificationItem {
  final int id;
  final String type;
  final String title;
  final String body;
  final String? referenceType;
  final int? referenceId;
  final bool read;
  final DateTime createdAt;

  NotificationItem({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.read,
    required this.createdAt,
    this.referenceType,
    this.referenceId,
  });

  factory NotificationItem.fromJson(Map<String, dynamic> json) {
    return NotificationItem(
      id: json['id'] as int,
      type: json['type']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      body: json['body']?.toString() ?? '',
      referenceType: json['referenceType']?.toString(),
      referenceId: json['referenceId'] as int?,
      read: json['read'] == true,
      createdAt:
          DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
    );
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
}
