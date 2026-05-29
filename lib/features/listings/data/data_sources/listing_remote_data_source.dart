// lib/features/listings/data/data_sources/listing_remote_data_source.dart

import 'dart:io';
import 'dart:convert';
import 'dart:math' as math;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../models/listing_model.dart';

class ListingRemoteDataSource {
  final FirebaseFirestore _firestore;

  static const _collection = 'listings';

  // ImgBB API Anahtarı (.env dosyasından okunacak)
  static String get _imgbbApiKey => dotenv.env['IMGBB_API_KEY'] ?? '';

  ListingRemoteDataSource({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  // ── Görsel Yükleme (ImgBB) ────────────────────────────────
  Future<List<String>> uploadImageFiles(List<File> images) async {
    if (_imgbbApiKey.isEmpty ||
        _imgbbApiKey.contains('BURAYA')) {
      throw Exception(
        'Lütfen listing_remote_data_source.dart dosyasına ImgBB API Key ekleyin.',
      );
    }

    final urls = <String>[];
    for (final file in images) {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('https://api.imgbb.com/1/upload?key=$_imgbbApiKey'),
      );

      request.files.add(await http.MultipartFile.fromPath('image', file.path));

      final response = await request.send();
      final responseString = await response.stream.bytesToString();
      final jsonMap = jsonDecode(responseString);

      if (response.statusCode == 200 && jsonMap['success'] == true) {
        urls.add(jsonMap['data']['url'] as String);
      } else {
        throw Exception('Resim yüklenemedi: ${jsonMap['error']?['message']}');
      }
    }
    return urls;
  }

  // ── İlan Oluşturma ────────────────────────────────────────
  Future<void> createListing(ListingModel model) async {
    await _firestore.collection(_collection).add(model.toFirestore());
    
    // Kullanıcının toplam ilan sayısını artır
    await _firestore.collection('users').doc(model.sellerId).update({
      'totalListings': FieldValue.increment(1),
    });
  }

  // ── Filtreleme ────────────────────────────────────────────
  Future<List<ListingModel>> filterListings({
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
    return snap.docs.map((d) => ListingModel.fromFirestore(d)).toList();
  }

  // ── Yakındaki İlanlar ─────────────────────────────────────
  /// Haversine formülü ile client-side yarıçap filtresi uygular.
  Future<List<ListingModel>> getNearbyListings({
    required double lat,
    required double lng,
    double radiusKm = 10,
  }) async {
    // Tüm aktif ilanları çekip haversine ile filtrele
    // (GeoFlutterFire kurulu değilken basit yaklaşım)
    final snap = await _firestore
        .collection(_collection)
        .where('isActive', isEqualTo: true)
        .orderBy('createdAt', descending: true)
        .limit(200)
        .get();

    return snap.docs
        .map((d) => ListingModel.fromFirestore(d))
        .where((l) => _haversineKm(lat, lng, l.lat, l.lng) <= radiusKm)
        .toList();
  }

  // ── Kullanıcı İlanları ────────────────────────────────────
  Future<List<ListingModel>> fetchUserActiveListings(String uid) async {
    final snap = await _firestore
        .collection(_collection)
        .where('sellerId', isEqualTo: uid)
        .where('isActive', isEqualTo: true)
        .orderBy('createdAt', descending: true)
        .get();
    return snap.docs.map((d) => ListingModel.fromFirestore(d)).toList();
  }

  // ── Tekil İlan ────────────────────────────────────────────
  Future<ListingModel?> getListingById(String id) async {
    final doc = await _firestore.collection(_collection).doc(id).get();
    if (!doc.exists) return null;
    return ListingModel.fromFirestore(doc);
  }

  // ── Çoklu İlan (Favoriler vb.) ────────────────────────────
  Future<List<ListingModel>> getListingsByIds(List<String> ids) async {
    if (ids.isEmpty) return [];
    
    final List<ListingModel> result = [];
    // Firestore whereIn max 10 item destekler, chunk yapıyoruz.
    for (var i = 0; i < ids.length; i += 10) {
      final chunk = ids.sublist(i, math.min(i + 10, ids.length));
      final snap = await _firestore
          .collection(_collection)
          .where(FieldPath.documentId, whereIn: chunk)
          .get();
      result.addAll(snap.docs.map((d) => ListingModel.fromFirestore(d)));
    }
    return result;
  }

  // ── Pasif Yap ─────────────────────────────────────────────
  Future<void> deactivateListing(String listingId) async {
    await _firestore.collection(_collection).doc(listingId).update({
      'isActive': false,
    });
  }

  // ── Satıldı Olarak İşaretle ───────────────────────────────
  Future<void> markAsSold(String listingId) async {
    // Önce ilan detaylarını al
    final doc = await _firestore.collection(_collection).doc(listingId).get();
    if (!doc.exists) return;

    final sellerId = doc.data()!['sellerId'] as String?;

    // İlanı satıldı olarak işaretle
    await _firestore.collection(_collection).doc(listingId).update({
      'isSold': true,
      'isActive': false,
    });

    // Satıcının toplam satış sayısını artır
    if (sellerId != null) {
      await _firestore.collection('users').doc(sellerId).update({
        'totalSales': FieldValue.increment(1),
      });
    }
  }

  // ── Haversine ─────────────────────────────────────────────
  static double _haversineKm(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const r = 6371.0;
    final dLat = _toRad(lat2 - lat1);
    final dLon = _toRad(lon2 - lon1);
    final a =
        math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_toRad(lat1)) *
            math.cos(_toRad(lat2)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    return r * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }

  static double _toRad(double deg) => deg * math.pi / 180;
}
