// lib/features/sales/data/data_sources/sales_remote_data_source.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/sale_transaction_model.dart';
import '../models/review_model.dart';
import '../../../notifications/data/models/notification_model.dart';
import '../../../messages/data/data_sources/realtime_db_data_source.dart';
import '../../../messages/domain/entities/message_entity.dart';

class SalesRemoteDataSource {
  final FirebaseFirestore _firestore;
  final RealtimeDbDataSource _rtdb;

  SalesRemoteDataSource({FirebaseFirestore? firestore, RealtimeDbDataSource? rtdb})
      : _firestore = firestore ?? FirebaseFirestore.instance,
        _rtdb = rtdb ?? RealtimeDbDataSource();

  // ── 1. Başlatma (İşlem Oluşturma) ──────────────────────────────────
  Future<void> initiateSale({
    required String listingId,
    required String sellerId,
    required String buyerId,
    required String initiatorId,
  }) async {
    // İlgili işlem direkt oluşturulur

    final newSale = SaleTransactionModel(
      id: '',
      listingId: listingId,
      sellerId: sellerId,
      buyerId: buyerId,
      initiatorId: initiatorId,
      status: 'pending',
      createdAt: DateTime.now(),
      expiresAt: DateTime.now().add(const Duration(hours: 72)),
    );

    final docRef = await _firestore.collection('sales').add(newSale.toFirestore());

    final initiatorDoc = await _firestore.collection('users').doc(initiatorId).get();
    final initiatorName = initiatorDoc.data()?['name'] ?? 'Bir kullanıcı';

    // Notification gönder
    final receiverId = initiatorId == sellerId ? buyerId : sellerId;
    final notifRef = _firestore.collection('notifications').doc();
    final notif = NotificationModel(
      id: notifRef.id,
      userId: receiverId,
      title: 'Satış Onayı Bekleniyor',
      message: '$initiatorName satışı tamamlamak istiyor. Lütfen işlemi onaylayın.',
      type: 'sale_initiated',
      relatedId: docRef.id,
      createdAt: DateTime.now(),
    );
    await notifRef.set(notif.toFirestore());

    // Sohbete sistem mesajı at
    _sendSystemMessage(buyerId, sellerId, 'Satış işlemi başlatıldı. Lütfen menüden onaylayın.');
  }

  // ── 2. Karşılıklı Onay ve Sayaç Artışı ──────────────────────────────
  Future<void> confirmSale(String transactionId, String currentUserId) async {
    final docRef = _firestore.collection('sales').doc(transactionId);
    
    // Idempotency & Atomicity için runTransaction kullanıyoruz
    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(docRef);
      if (!snapshot.exists) {
        throw Exception('İşlem bulunamadı.');
      }

      final currentUserRef = _firestore.collection('users').doc(currentUserId);
      final currentUserSnap = await transaction.get(currentUserRef);
      
      final data = snapshot.data()!;
      final status = data['status'];
      final expiresAt = (data['expiresAt'] as Timestamp).toDate();
      final initiatorId = data['initiatorId'];
      final sellerId = data['sellerId'];
      final buyerId = data['buyerId'];
      
      if (status != 'pending') {
        throw Exception('Bu işlem zaten $status durumunda.');
      }
      
      if (DateTime.now().isAfter(expiresAt)) {
        transaction.update(docRef, {'status': 'expired'});
        throw Exception('Bu işlemin onay süresi dolmuş.');
      }
      
      // Karşılıklı rıza: Başlatan kişi onaylayamaz.
      if (initiatorId == currentUserId) {
        throw Exception('İşlemi başlatan kişi onaylayamaz. Karşı tarafın onayı bekleniyor.');
      }
      
      // Sadece alıcı veya satıcı onaylayabilir
      if (currentUserId != sellerId && currentUserId != buyerId) {
        throw Exception('Bu işlemi onaylama yetkiniz yok.');
      }

      // Tüm kontroller geçtiğine göre işlemi direkt onaylayabiliriz.
      final currentName = currentUserSnap.exists ? (currentUserSnap.data()!['name'] ?? 'Karşı taraf') : 'Karşı taraf';
      
      // Her şey uygun, onaylayalım ve seller'ın sayacını atomik olarak artıralım
      transaction.update(docRef, {'status': 'confirmed'});
      
      final sellerRef = _firestore.collection('users').doc(sellerId);
      transaction.update(sellerRef, {
        'totalSales': FieldValue.increment(1),
      });

      // İlanı satıldı ve pasif olarak işaretle
      final listingId = data['listingId'];
      final listingRef = _firestore.collection('listings').doc(listingId);
      transaction.update(listingRef, {
        'isActive': false,
        'isSold': true,
      });

      // Başlatan kişiye onaylandı bildirimi
      final notifRef = _firestore.collection('notifications').doc();
      final notif = NotificationModel(
        id: notifRef.id,
        userId: initiatorId,
        title: 'Satış Onaylandı',
        message: 'Satış işleminiz $currentName tarafından onaylandı. Lütfen değerlendirme yapın.',
        type: 'sale_confirmed',
        relatedId: transactionId,
        createdAt: DateTime.now(),
      );
      transaction.set(notifRef, notif.toFirestore());
    });

    // Transaction başarılı olunca sistem mesajı at
    final docSnap = await docRef.get();
    final d = docSnap.data()!;
    _sendSystemMessage(d['buyerId'], d['sellerId'], 'Satış başarıyla onaylandı! Lütfen menüden birbirinizi değerlendirin.');
  }

  // ── 3. İptal Etme (Reddetme) ────────────────────────────────────────
  Future<void> rejectSale(String transactionId, String currentUserId) async {
    final docRef = _firestore.collection('sales').doc(transactionId);
    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(docRef);
      if (!snapshot.exists) throw Exception('İşlem bulunamadı.');

      final currentUserRef = _firestore.collection('users').doc(currentUserId);
      final currentUserSnap = await transaction.get(currentUserRef);
      
      final data = snapshot.data()!;
      if (data['status'] != 'pending') throw Exception('Sadece bekleyen işlemler reddedilebilir.');
      
      if (currentUserId != data['sellerId'] && currentUserId != data['buyerId']) {
        throw Exception('Yetkisiz işlem.');
      }
      
      final currentName = currentUserSnap.exists ? (currentUserSnap.data()!['name'] ?? 'Karşı taraf') : 'Karşı taraf';

      transaction.update(docRef, {'status': 'cancelled'});

      // Başlatan kişiye reddedildi bildirimi
      final initiatorId = data['initiatorId'];
      final notifRef = _firestore.collection('notifications').doc();
      final notif = NotificationModel(
        id: notifRef.id,
        userId: initiatorId,
        title: 'Satış Reddedildi',
        message: '$currentName satış işlemini onaylamadı.',
        type: 'sale_rejected',
        relatedId: transactionId,
        createdAt: DateTime.now(),
      );
      transaction.set(notifRef, notif.toFirestore());
    });

    final docSnap = await docRef.get();
    final d = docSnap.data()!;
    _sendSystemMessage(d['buyerId'], d['sellerId'], 'Satış işlemi karşı taraf tarafından reddedildi.');
  }

  // ── 4. Puanlama Kilidi ve Anti-Spam (Yorum) ──────────────────────────
  Future<void> rateTransaction({
    required String transactionId,
    required String reviewerId,
    required double rating,
    String? comment,
  }) async {
    final docRef = _firestore.collection('sales').doc(transactionId);
    
    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(docRef);
      if (!snapshot.exists) throw Exception('İşlem bulunamadı.');
      
      final data = snapshot.data()!;
      if (data['status'] != 'confirmed') {
        throw Exception('Sadece onaylanmış işlemler puanlanabilir.');
      }
      
      final isSeller = reviewerId == data['sellerId'];
      final isBuyer = reviewerId == data['buyerId'];
      
      if (!isSeller && !isBuyer) {
        throw Exception('Bu işlemi puanlama yetkiniz yok.');
      }
      
      // Sadece 1 kez puan verilebilir kuralı
      if (isSeller && data['sellerRated'] == true) {
        throw Exception('Bu işlem için zaten puan verdiniz.');
      }
      if (isBuyer && data['buyerRated'] == true) {
        throw Exception('Bu işlem için zaten puan verdiniz.');
      }
      
      // Puan veren kullanıcının bilgileri
      final reviewerRef = _firestore.collection('users').doc(reviewerId);
      final reviewerSnap = await transaction.get(reviewerRef);

      // Değerlendirilen kullanıcının bilgileri
      final revieweeId = isSeller ? data['buyerId'] : data['sellerId'];
      final revieweeRef = _firestore.collection('users').doc(revieweeId);
      final revieweeSnap = await transaction.get(revieweeRef);

      final reviewerName = reviewerSnap.exists ? (reviewerSnap.data()!['name'] ?? 'Bir kullanıcı') : 'Bir kullanıcı';
      bool isVerified = true;
      
      final reviewDocRef = _firestore.collection('reviews').doc();
      
      final reviewModel = ReviewModel(
        id: reviewDocRef.id,
        transactionId: transactionId,
        reviewerId: reviewerId,
        revieweeId: revieweeId,
        rating: rating,
        comment: comment,
        isVerified: isVerified,
        createdAt: DateTime.now(),
      );
      
      transaction.set(reviewDocRef, reviewModel.toFirestore());
      
      // İşlem belgesinde puan verildiğini kaydet
      transaction.update(docRef, {
        isSeller ? 'sellerRated' : 'buyerRated': true,
      });
      
      // Onaysız / Doğrulanmamış puanlar profil metriklerine KESİNLİKLE YANSIMAZ
      if (isVerified) {
        if (revieweeSnap.exists) {
          final revieweeData = revieweeSnap.data()!;
          final currentTotalRatings = (revieweeData['totalRatings'] as num?)?.toInt() ?? 0;
          final currentRating = (revieweeData['rating'] as num?)?.toDouble() ?? 0.0;
          
          final newTotalRatings = currentTotalRatings + 1;
          final newRating = ((currentRating * currentTotalRatings) + rating) / newTotalRatings;
          
          transaction.update(revieweeRef, {
            'totalRatings': newTotalRatings,
            'rating': newRating,
          });
        }
      }

      // Değerlendirilen kişiye bildirim
      final notifRef = _firestore.collection('notifications').doc();
      final notif = NotificationModel(
        id: notifRef.id,
        userId: revieweeId,
        title: 'Yeni Bir Değerlendirme Aldınız',
        message: '$reviewerName sizinle yaptığı satış sonrası sizi değerlendirdi.',
        type: 'review_received',
        relatedId: reviewDocRef.id,
        createdAt: DateTime.now(),
      );
      transaction.set(notifRef, notif.toFirestore());
    });
  }

  // Helper method for system messages
  Future<void> _sendSystemMessage(String buyerId, String sellerId, String text) async {
    try {
      // Use buyerId as the 'sender' of system messages or use a special ID like 'system'. 
      // But for simplicity, we'll just send it. Let's use 'system' as senderId.
      final roomId = [buyerId, sellerId]..sort();
      final roomString = '${roomId[0]}_${roomId[1]}';
      
      final msg = MessageEntity(
        id: '',
        senderId: 'system',
        text: text,
        sentAt: DateTime.now(),
      );
      await _rtdb.sendMessage(roomString, msg);
    } catch (e) {
      // ignore
    }
  }
}
