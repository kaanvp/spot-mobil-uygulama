// lib/features/messages/domain/entities/chat_room_entity.dart

class ChatRoomEntity {
  final String roomId;
  final String buyerId;
  final String sellerId;
  final String? listingId;
  final String? listingTitle;
  final String? buyerName;
  final String? sellerName;
  final String? lastMessage;
  final DateTime? lastMessageAt;
  final String? lastMessageSenderId;
  final int unreadCount;

  /// Per-user soft delete: odanın bu kullanıcı için ne zaman silindiği.
  /// watchMessages'ta bu timestamp'ten önceki mesajlar filtrelenir.
  final Map<String, DateTime>? clearedAt;

  /// Per-user gizleme: {uid: true} ise oda bu kullanıcının listesinde gözükmez.
  final Map<String, bool>? hiddenFor;

  const ChatRoomEntity({
    required this.roomId,
    required this.buyerId,
    required this.sellerId,
    this.listingId,
    this.listingTitle,
    this.buyerName,
    this.sellerName,
    this.lastMessage,
    this.lastMessageAt,
    this.lastMessageSenderId,
    this.unreadCount = 0,
    this.clearedAt,
    this.hiddenFor,
  });

  String otherUserName(String currentUserId) {
    if (currentUserId == buyerId) return sellerName ?? 'Satıcı';
    return buyerName ?? 'Alıcı';
  }

  String otherUserId(String currentUserId) {
    if (currentUserId == buyerId) return sellerId;
    return buyerId;
  }

  /// Belirli bir kullanıcı için clearedAt timestamp'ini döner.
  DateTime? clearedAtFor(String userId) => clearedAt?[userId];
}
