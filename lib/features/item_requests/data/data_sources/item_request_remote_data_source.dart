// lib/features/item_requests/data/data_sources/item_request_remote_data_source.dart

import 'dart:math' as math;
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/item_request_model.dart';

class ItemRequestRemoteDataSource {
  final FirebaseFirestore _firestore;
  static const _collection = 'item_requests';

  ItemRequestRemoteDataSource({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  Future<void> createRequest(ItemRequestModel model) async {
    final docRef = await _firestore.collection(_collection).add(model.toFirestore());
    
    // Basit bir yakındakilere bildirim gönderme simülasyonu
    // Gerçekte Cloud Functions ile yapılması daha doğru olur
    _notifyNearbySellers(docRef.id, model);
  }

  Future<void> _notifyNearbySellers(String requestId, ItemRequestModel request) async {
    try {
      // Aktif olan ve yakın konumlardaki satıcıları bulmak için tüm listings taranır 
      // (Gerçek projede geofirestore vs. ile optimize edilir)
      final listingsSnap = await _firestore.collection('listings')
          .where('isActive', isEqualTo: true)
          .where('category', isEqualTo: request.category)
          .get();

      final Set<String> notifiedSellers = {};

      for (var doc in listingsSnap.docs) {
        final data = doc.data();
        final loc = data['location'] as GeoPoint?;
        if (loc == null) continue;

        final sellerId = data['sellerId'] as String;
        if (sellerId == request.requesterId) continue;
        if (notifiedSellers.contains(sellerId)) continue;

        final dist = _haversineKm(request.lat, request.lng, loc.latitude, loc.longitude);
        if (dist <= request.radiusKm) {
          // Bildirim oluştur
          await _firestore.collection('notifications').add({
            'userId': sellerId,
            'title': 'Yakınında yeni bir arayış var!',
            'message': '${request.requesterName}, "${request.title}" arıyor.',
            'type': 'item_request_nearby',
            'relatedId': requestId,
            'isRead': false,
            'createdAt': FieldValue.serverTimestamp(),
          });
          notifiedSellers.add(sellerId);
        }
      }
    } catch (e) {
      // Sessizce yoksay (bildirim kritik hata değil)
    }
  }

  Future<List<ItemRequestModel>> getNearbyRequests({
    required double lat,
    required double lng,
    double radiusKm = 10,
  }) async {
    final snap = await _firestore
        .collection(_collection)
        .where('isActive', isEqualTo: true)
        .orderBy('createdAt', descending: true)
        .limit(200)
        .get();

    return snap.docs
        .map((d) => ItemRequestModel.fromFirestore(d))
        .where((r) => _haversineKm(lat, lng, r.lat, r.lng) <= radiusKm)
        .toList();
  }

  Future<List<ItemRequestModel>> filterRequests({
    String? city,
    String? category,
  }) async {
    Query query = _firestore
        .collection(_collection)
        .where('isActive', isEqualTo: true)
        .orderBy('createdAt', descending: true);

    if (city != null && city.isNotEmpty) {
      query = query.where('city', isEqualTo: city);
    }
    if (category != null && category.isNotEmpty && category != 'Tümü') {
      query = query.where('category', isEqualTo: category);
    }

    final snap = await query.limit(50).get();
    return snap.docs.map((d) => ItemRequestModel.fromFirestore(d)).toList();
  }

  Future<ItemRequestModel?> getRequestById(String id) async {
    final doc = await _firestore.collection(_collection).doc(id).get();
    if (!doc.exists) return null;
    return ItemRequestModel.fromFirestore(doc);
  }

  Future<void> deactivateRequest(String requestId) async {
    await _firestore.collection(_collection).doc(requestId).update({
      'isActive': false,
    });
  }

  Future<void> respondToRequest(String requestId, String sellerId, String listingId) async {
    final doc = await _firestore.collection(_collection).doc(requestId).get();
    if (!doc.exists) return;
    
    // Yanıt sayısını artır
    await doc.reference.update({'responseCount': FieldValue.increment(1)});
    
    // Alıcıya bildirim gönder
    final requesterId = doc.data()!['requesterId'] as String;
    
    await _firestore.collection('notifications').add({
      'userId': requesterId,
      'title': 'Talebinize bir yanıt var!',
      'message': 'Biri "${doc.data()!['title']}" talebinize bir ilan önerdi.',
      'type': 'item_request_response',
      'relatedId': listingId, // Yönlendirilecek ilan
      'isRead': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<List<ItemRequestModel>> fetchUserRequests(String uid) async {
    final snap = await _firestore
        .collection(_collection)
        .where('requesterId', isEqualTo: uid)
        .where('isActive', isEqualTo: true)
        .orderBy('createdAt', descending: true)
        .get();
    return snap.docs.map((d) => ItemRequestModel.fromFirestore(d)).toList();
  }

  static double _haversineKm(double lat1, double lon1, double lat2, double lon2) {
    const r = 6371.0;
    final dLat = _toRad(lat2 - lat1);
    final dLon = _toRad(lon2 - lon1);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_toRad(lat1)) * math.cos(_toRad(lat2)) *
        math.sin(dLon / 2) * math.sin(dLon / 2);
    return r * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }

  static double _toRad(double deg) => deg * math.pi / 180;
}
