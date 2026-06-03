// lib/features/messages/presentation/providers/messages_provider.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/data_sources/realtime_db_data_source.dart';
import '../../domain/entities/chat_room_entity.dart';
import '../../domain/entities/message_entity.dart';

// ── Data source provider ──────────────────────────────────
final realtimeDbDataSourceProvider = Provider<RealtimeDbDataSource>(
  (_) => RealtimeDbDataSource(),
);

// ── Mesajları dinle ───────────────────────────────────────
// clearedAfterMs: Kullanıcının sohbeti sildiği timestamp (ms).
// Bu tarihten önceki mesajlar filtrelenir.
// userId: Kullanıcının sildiği (deletedFor) mesajları gizlemek için.
final watchMessagesProvider = StreamProvider.family
    .autoDispose<List<MessageEntity>, ({String roomId, int? clearedAfterMs, String? userId})>(
  (ref, params) => ref.watch(realtimeDbDataSourceProvider).watchMessages(
        params.roomId,
        clearedAfterMs: params.clearedAfterMs,
        userId: params.userId,
      ),
);

// ── Kullanıcı sohbet odaları — Gerçek Zamanlı ────────────
// FutureProvider yerine StreamProvider: diğer kullanıcı mesaj atınca
// veya oda oluşturulunca/silinince liste otomatik güncellenir.
final userChatRoomsProvider =
    StreamProvider.family.autoDispose<List<ChatRoomEntity>, String>(
  (ref, uid) =>
      ref.watch(realtimeDbDataSourceProvider).watchUserChatRooms(uid),
);

// ── Aktif oda ID ──────────────────────────────────────────
final activeChatRoomIdProvider = StateProvider<String?>((ref) => null);

// ── Toplam Okunmamış Mesaj Sayısı ──────────────────────────
final unreadMessagesCountProvider =
    StreamProvider.family<int, String>((ref, uid) {
  return ref
      .watch(realtimeDbDataSourceProvider)
      .watchUnreadMessagesCount(uid);
});
