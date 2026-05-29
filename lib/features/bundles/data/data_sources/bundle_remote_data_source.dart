// lib/features/bundles/data/data_sources/bundle_remote_data_source.dart

import 'dart:io';
import 'dart:convert';
import 'dart:math' as math;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../models/bundle_model.dart';

class BundleRemoteDataSource {
  final FirebaseFirestore _firestore;
  static const _collection = 'bundles';
  static String get _imgbbApiKey => dotenv.env['IMGBB_API_KEY'] ?? '';

  BundleRemoteDataSource({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  Future<List<String>> uploadImageFiles(List<File> images) async {
    if (_imgbbApiKey.isEmpty || _imgbbApiKey.contains('BURAYA')) {
      throw Exception('Lütfen ImgBB API Key ekleyin.');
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

  Future<void> createBundle(BundleModel model) async {
    await _firestore.collection(_collection).add(model.toFirestore());
  }

  Future<List<BundleModel>> getNearbyBundles({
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
        .map((d) => BundleModel.fromFirestore(d))
        .where((b) => _haversineKm(lat, lng, b.lat, b.lng) <= radiusKm)
        .toList();
  }

  Future<List<BundleModel>> filterBundles({String? city}) async {
    Query query = _firestore
        .collection(_collection)
        .where('isActive', isEqualTo: true)
        .orderBy('createdAt', descending: true);

    if (city != null && city.isNotEmpty) {
      query = query.where('city', isEqualTo: city);
    }

    final snap = await query.limit(50).get();
    return snap.docs.map((d) => BundleModel.fromFirestore(d)).toList();
  }

  Future<BundleModel?> getBundleById(String id) async {
    final doc = await _firestore.collection(_collection).doc(id).get();
    if (!doc.exists) return null;
    
    // View count artır
    await doc.reference.update({'viewCount': FieldValue.increment(1)});
    
    return BundleModel.fromFirestore(doc);
  }

  Future<void> deactivateBundle(String bundleId) async {
    await _firestore.collection(_collection).doc(bundleId).update({
      'isActive': false,
    });
  }

  Future<void> markBundleItemSold(String bundleId, String itemId) async {
    final doc = await _firestore.collection(_collection).doc(bundleId).get();
    if (!doc.exists) return;

    final data = doc.data()!;
    final items = List<Map<String, dynamic>>.from(data['items'] ?? []);
    
    for (var i = 0; i < items.length; i++) {
      if (items[i]['id'] == itemId) {
        items[i]['isSold'] = true;
        break;
      }
    }

    await _firestore.collection(_collection).doc(bundleId).update({'items': items});
  }

  Future<List<BundleModel>> fetchUserBundles(String uid) async {
    final snap = await _firestore
        .collection(_collection)
        .where('sellerId', isEqualTo: uid)
        .where('isActive', isEqualTo: true)
        .orderBy('createdAt', descending: true)
        .get();
    return snap.docs.map((d) => BundleModel.fromFirestore(d)).toList();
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
