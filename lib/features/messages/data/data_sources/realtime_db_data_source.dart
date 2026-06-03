// lib/features/messages/data/data_sources/realtime_db_data_source.dart

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';
import '../../domain/entities/chat_room_entity.dart';
import '../../domain/entities/message_entity.dart';

class RealtimeDbDataSource {
  static const _dbUrl =
      'https://spot-uygulamasi-default-rtdb.europe-west1.firebasedatabase.app';

  final FirebaseDatabase _db;

  RealtimeDbDataSource({FirebaseDatabase? db})
      : _db = db ??
            FirebaseDatabase.instanceFor(
              app: Firebase.app(),
              databaseURL: _dbUrl,
            );

  // ── Oda Oluştur / Getir ───────────────────────────────────
  /// buyerId, sellerId ve listingId'den deterministik roomId üretir.
  /// Her ürün için ayrı sohbet odası oluşturulur.
  String _buildRoomId(String buyerId, String sellerId, {String? listingId}) {
    final sorted = [buyerId, sellerId]..sort();
    final base = '${sorted[0]}_${sorted[1]}';
    return listingId != null ? '${base}_$listingId' : base;
  }

  Future<String> createOrGetChatRoom(
    String buyerId,
    String sellerId, {
    String? listingId,
    String? listingTitle,
    String? buyerName,
    String? sellerName,
  }) async {
    try {
      final roomId = _buildRoomId(buyerId, sellerId, listingId: listingId);
      final ref = _db.ref('chatRooms/$roomId');
      final snap = await ref.get().timeout(const Duration(seconds: 10));

      if (!snap.exists) {
        // Yeni oda oluştur
        await ref.set({
          'buyerId': buyerId,
          'sellerId': sellerId,
          'buyerName': buyerName,
          'sellerName': sellerName,
          'listingId': listingId,
          'listingTitle': listingTitle,
          'lastMessage': null,
          'lastMessageAt': null,
          'createdAt': ServerValue.timestamp,
        });
      } else {
        // Oda zaten var — buyerId için gizleme bayrağını kaldır
        // (kullanıcı sohbeti silmiş olsa bile yeni konuşma başlatıyor)
        final updates = <String, dynamic>{
          'hiddenFor/$buyerId': null,
          'clearedAt/$buyerId': ServerValue.timestamp,
        };
        // Kullanıcı adları güncellenmiş olabilir
        if (buyerName != null) updates['buyerName'] = buyerName;
        if (sellerName != null) updates['sellerName'] = sellerName;
        await ref.update(updates);
      }
      return roomId;
    } catch (e) {
      debugPrint('createOrGetChatRoom error: $e');
      rethrow;
    }
  }

  // ── Mesajları Dinle ───────────────────────────────────────
  /// [clearedAfterMs] verilirse, bu timestamp'ten önceki mesajlar filtrelenir.
  /// [userId] verilirse, kullanıcının sildiği (deletedFor) mesajlar gizlenir.
  Stream<List<MessageEntity>> watchMessages(
    String roomId, {
    int? clearedAfterMs,
    String? userId,
  }) {
    return _db
        .ref('messages/$roomId')
        .orderByChild('sentAt')
        .onValue
        .map((event) {
      final data = event.snapshot.value;
      if (data == null) return <MessageEntity>[];
      try {
        final map = Map<String, dynamic>.from(data as Map);
        final messages = map.entries.map((e) {
          final m = Map<String, dynamic>.from(e.value as Map);

          // deletedFor map'ini parse et
          Map<String, bool>? deletedForMap;
          final rawDeletedFor = m['deletedFor'];
          if (rawDeletedFor is Map) {
            deletedForMap = {};
            rawDeletedFor.forEach((k, v) {
              if (v == true) deletedForMap![k.toString()] = true;
            });
          }

          return MessageEntity(
            id: e.key,
            senderId: m['senderId'] as String? ?? '',
            text: m['text'] as String? ?? '',
            sentAt: DateTime.fromMillisecondsSinceEpoch(
                m['sentAt'] as int? ?? 0),
            isRead: m['isRead'] as bool? ?? false,
            deletedFor: deletedForMap,
          );
        }).toList()
          ..sort((a, b) => a.sentAt.compareTo(b.sentAt));

        // Per-user deletedFor filtresi: kullanıcının sildiği mesajları gizle
        var filtered = messages.where((m) {
          if (userId != null && m.deletedFor?[userId] == true) return false;
          return true;
        });

        // Per-user clearedAt filtresi: silinme tarihinden önceki mesajları gizle
        if (clearedAfterMs != null) {
          final clearedDate =
              DateTime.fromMillisecondsSinceEpoch(clearedAfterMs);
          filtered = filtered.where((m) => m.sentAt.isAfter(clearedDate));
        }

        return filtered.toList();
      } catch (e) {
        debugPrint('watchMessages parse error: $e');
        return <MessageEntity>[];
      }
    });
  }

  // ── Mesaj Gönder ──────────────────────────────────────────
  Future<void> sendMessage(String roomId, MessageEntity message) async {
    try {
      final messagesRef = _db.ref('messages/$roomId').push();
      await messagesRef.set({
        'senderId': message.senderId,
        'text': message.text,
        'sentAt': ServerValue.timestamp,
        'isRead': false,
      }).timeout(const Duration(seconds: 10));

      // Sadece mesajı gönderenin gizliliğini kaldır.
      // Karşı taraf sohbeti silmişse, onun gizliliği korunur.
      await _db.ref('chatRooms/$roomId').update({
        'lastMessage': message.text,
        'lastMessageAt': ServerValue.timestamp,
        'lastMessageSenderId': message.senderId,
        'hiddenFor/${message.senderId}': null,
      });
    } catch (e) {
      debugPrint('sendMessage error: $e');
      rethrow;
    }
  }

  // ── Kullanıcı Odaları — Gerçek Zamanlı Stream ─────────────
  Stream<List<ChatRoomEntity>> watchUserChatRooms(String uid) {
    return _db.ref('chatRooms').onValue.map((event) {
      final data = event.snapshot.value;
      if (data == null) return <ChatRoomEntity>[];
      try {
        final map = Map<String, dynamic>.from(data as Map);
        return map.entries
            .where((e) {
              final room = Map<String, dynamic>.from(e.value as Map);
              // Katılımcı mı?
              final isParticipant =
                  room['buyerId'] == uid || room['sellerId'] == uid;
              if (!isParticipant) return false;
              // Bu kullanıcı için gizlenmiş mi?
              final hiddenForMap = room['hiddenFor'];
              if (hiddenForMap is Map && hiddenForMap[uid] == true) {
                return false;
              }
              return true;
            })
            .map((e) => _parseRoom(e.key, e.value))
            .toList()
          ..sort((a, b) {
            final aTime = a.lastMessageAt;
            final bTime = b.lastMessageAt;
            if (aTime == null && bTime == null) return 0;
            if (aTime == null) return 1;
            if (bTime == null) return -1;
            return bTime.compareTo(aTime); // En yeni üstte
          });
      } catch (e) {
        debugPrint('watchUserChatRooms parse error: $e');
        return <ChatRoomEntity>[];
      }
    });
  }

  /// Map verisini `ChatRoomEntity`'ye dönüştürür.
  ChatRoomEntity _parseRoom(String roomId, dynamic rawValue) {
    final room = Map<String, dynamic>.from(rawValue as Map);

    // clearedAt: {uid: timestamp} map'ini parse et
    Map<String, DateTime>? clearedAtMap;
    final rawClearedAt = room['clearedAt'];
    if (rawClearedAt is Map) {
      clearedAtMap = {};
      rawClearedAt.forEach((k, v) {
        if (v is int) {
          clearedAtMap![k.toString()] =
              DateTime.fromMillisecondsSinceEpoch(v);
        }
      });
    }

    // hiddenFor: {uid: true} map'ini parse et
    Map<String, bool>? hiddenForMap;
    final rawHiddenFor = room['hiddenFor'];
    if (rawHiddenFor is Map) {
      hiddenForMap = {};
      rawHiddenFor.forEach((k, v) {
        if (v == true) hiddenForMap![k.toString()] = true;
      });
    }

    return ChatRoomEntity(
      roomId: roomId,
      buyerId: room['buyerId'] as String? ?? '',
      sellerId: room['sellerId'] as String? ?? '',
      listingId: room['listingId'] as String?,
      listingTitle: room['listingTitle'] as String?,
      buyerName: room['buyerName'] as String?,
      sellerName: room['sellerName'] as String?,
      lastMessage: room['lastMessage'] as String?,
      lastMessageAt: room['lastMessageAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(
              room['lastMessageAt'] as int)
          : null,
      lastMessageSenderId: room['lastMessageSenderId'] as String?,
      clearedAt: clearedAtMap,
      hiddenFor: hiddenForMap,
    );
  }

  // ── Mesajları Okundu İşaretle ─────────────────────────────
  Future<void> markMessagesAsRead(String roomId, String userId) async {
    try {
      final messagesRef = _db.ref('messages/$roomId');
      final snapshot = await messagesRef.get();

      if (snapshot.exists) {
        final Map<dynamic, dynamic> messages = snapshot.value as Map;
        final updates = <String, dynamic>{};

        messages.forEach((key, value) {
          final msgData = Map<String, dynamic>.from(value as Map);
          if (msgData['senderId'] != userId && msgData['isRead'] == false) {
            updates['$key/isRead'] = true;
          }
        });

        if (updates.isNotEmpty) {
          await messagesRef.update(updates);
        }
      }
    } catch (e) {
      debugPrint('markMessagesAsRead error: $e');
    }
  }

  // ── Toplam Okunmamış Mesaj Sayısını Dinle ──────────────────
  /// hiddenFor ve clearedAt dikkate alınarak hesaplanır.
  /// Kullanıcının sildiği odalardaki mesajlar sayılmaz.
  Stream<int> watchUnreadMessagesCount(String userId) {
    // chatRooms ve messages stream'lerini birlikte dinle
    return _db.ref('chatRooms').onValue.asyncMap((roomsEvent) async {
      final roomsData = roomsEvent.snapshot.value;
      if (roomsData == null) return 0;

      final roomsMap = Map<String, dynamic>.from(roomsData as Map);

      // Bu kullanıcıya ait ve gizlenmemiş odaları filtrele
      final visibleRooms = <String, int?>{}; // roomId -> clearedAtMs
      roomsMap.forEach((roomId, roomValue) {
        final room = Map<String, dynamic>.from(roomValue as Map);
        final isParticipant =
            room['buyerId'] == userId || room['sellerId'] == userId;
        if (!isParticipant) return;

        // hiddenFor kontrolü
        final hiddenForMap = room['hiddenFor'];
        if (hiddenForMap is Map && hiddenForMap[userId] == true) return;

        // clearedAt timestamp'ini al
        int? clearedMs;
        final clearedAtMap = room['clearedAt'];
        if (clearedAtMap is Map && clearedAtMap[userId] is int) {
          clearedMs = clearedAtMap[userId] as int;
        }
        visibleRooms[roomId] = clearedMs;
      });

      if (visibleRooms.isEmpty) return 0;

      // Mesajları kontrol et
      final messagesSnap = await _db.ref('messages').get();
      final messagesData = messagesSnap.value;
      if (messagesData == null) return 0;

      int count = 0;
      final allMessages = Map<String, dynamic>.from(messagesData as Map);

      for (final entry in visibleRooms.entries) {
        final roomId = entry.key;
        final clearedMs = entry.value;
        final roomMessages = allMessages[roomId];
        if (roomMessages is! Map) continue;

        roomMessages.forEach((msgId, msgDataMap) {
          final msgData = Map<String, dynamic>.from(msgDataMap as Map);
          if (msgData['senderId'] == userId) return;
          if (msgData['isRead'] == true) return;

          // deletedFor kontrolü
          final deletedFor = msgData['deletedFor'];
          if (deletedFor is Map && deletedFor[userId] == true) return;

          // clearedAt kontrolü
          if (clearedMs != null) {
            final sentAt = msgData['sentAt'] as int? ?? 0;
            if (sentAt <= clearedMs) return;
          }

          count++;
        });
      }

      return count;
    });
  }

  // ── Soft Delete — Kullanıcı için sohbeti gizle ────────────
  /// Firebase'den silmez; sadece bu kullanıcı için gizler.
  /// [clearedAt] olarak anı kaydeder — bu tarihten önceki mesajlar gizlenir.
  Future<void> softDeleteChatRoom(String roomId, String userId) async {
    try {
      await _db.ref('chatRooms/$roomId').update({
        'hiddenFor/$userId': true,
        'clearedAt/$userId': ServerValue.timestamp,
      });
      // Sohbet gizlendiğinde okunmamış mesaj kalmasın ki sayaçta (kırmızı rozet) gözükmesin
      await markMessagesAsRead(roomId, userId);
    } catch (e) {
      debugPrint('softDeleteChatRoom error: $e');
      rethrow;
    }
  }

  // ── Hard Delete (Yönetici / Temizlik) ─────────────────────
  /// Her iki kullanıcı da silmişse veya admin tarafından kullanılır.
  Future<void> deleteChatRoom(String roomId) async {
    try {
      await _db.ref('messages/$roomId').remove();
      await _db.ref('chatRooms/$roomId').remove();
    } catch (e) {
      debugPrint('deleteChatRoom error: $e');
      rethrow;
    }
  }

  // ── Tek Mesaj Sil (Per-User Soft Delete) ───────────────────
  /// Mesajı Firebase'den silmez, sadece bu kullanıcı için gizler.
  Future<void> softDeleteMessage(
      String roomId, String messageId, String userId) async {
    try {
      await _db.ref('messages/$roomId/$messageId').update({
        'deletedFor/$userId': true,
      });
    } catch (e) {
      debugPrint('softDeleteMessage error: $e');
      rethrow;
    }
  }
}