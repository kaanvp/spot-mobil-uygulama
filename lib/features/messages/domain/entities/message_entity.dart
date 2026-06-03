// lib/features/messages/domain/entities/message_entity.dart

class MessageEntity {
  final String id;
  final String senderId;
  final String text;
  final DateTime sentAt;
  final bool isRead;

  /// Per-user soft delete: {uid: true} ise mesaj o kullanıcıya gösterilmez.
  final Map<String, bool>? deletedFor;

  const MessageEntity({
    required this.id,
    required this.senderId,
    required this.text,
    required this.sentAt,
    this.isRead = false,
    this.deletedFor,
  });
}
