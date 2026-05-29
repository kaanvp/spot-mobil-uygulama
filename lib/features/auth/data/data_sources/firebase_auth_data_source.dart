// lib/features/auth/data/data_sources/firebase_auth_data_source.dart

import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/user_model.dart';

class FirebaseAuthDataSource {
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  FirebaseAuthDataSource({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  // ── Auth State ────────────────────────────────────────────
  Stream<UserModel?> authStateChanges() {
    return _auth.authStateChanges().asyncMap((firebaseUser) async {
      if (firebaseUser == null) return null;
      final doc = await _firestore.collection('users').doc(firebaseUser.uid).get();
      if (!doc.exists) {
        return UserModel(
          uid: firebaseUser.uid,
          name: firebaseUser.displayName ?? '',
          email: firebaseUser.email ?? '',
          phone: '',
          photoUrl: firebaseUser.photoURL,
        );
      }
      return UserModel.fromFirestore(firebaseUser.uid, doc.data()!);
    });
  }

  // ── Sign In ───────────────────────────────────────────────
  Future<UserModel> signInWithEmail(String email, String password) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    return await _fetchUserModel(credential.user!.uid);
  }

  // ── Sign Up ───────────────────────────────────────────────
  Future<UserModel> signUp({
    required String name,
    required String email,
    required String password,
    required String phone,
  }) async {
    // 1. Firebase Auth'ta kullanıcı oluştur
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final uid = credential.user!.uid;

    // 2. Display name güncelle
    await credential.user!.updateDisplayName(name.trim());

    // 3. Firestore > users koleksiyonuna yaz
    final model = UserModel(
      uid: uid,
      name: name.trim(),
      email: email.trim(),
      phone: phone.trim(),
    );
    await _firestore
        .collection('users')
        .doc(uid)
        .set(model.toFirestore());

    return model;
  }

  // ── Sign Out ──────────────────────────────────────────────
  Future<void> signOut() => _auth.signOut();

  // ── Update Profile ────────────────────────────────────────
  Future<void> updateProfile({
    required String uid,
    String? name,
    String? phone,
    String? city,
    String? district,
    String? neighborhood,
    double? lat,
    double? lng,
    String? fullAddress,
    String? photoUrl,
  }) async {
    final updateData = <String, dynamic>{};
    if (name != null) updateData['name'] = name;
    if (phone != null) updateData['phone'] = phone;
    if (city != null) updateData['city'] = city;
    if (district != null) updateData['district'] = district;
    if (neighborhood != null) updateData['neighborhood'] = neighborhood;
    if (fullAddress != null) updateData['fullAddress'] = fullAddress;
    if (photoUrl != null) updateData['photoUrl'] = photoUrl;
    if (lat != null && lng != null) {
      updateData['location'] = GeoPoint(lat, lng);
    }
    if (updateData.isNotEmpty) {
      await _firestore.collection('users').doc(uid).update(updateData);
    }
    // Firebase Auth display name ve photo URL de güncelle
    if (_auth.currentUser != null) {
      if (name != null) {
        await _auth.currentUser!.updateDisplayName(name);
      }
      if (photoUrl != null) {
        await _auth.currentUser!.updatePhotoURL(photoUrl);
      }
    }
  }

  // ── Helpers ───────────────────────────────────────────────
  Future<UserModel?> fetchUserById(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists) {
        return UserModel.fromFirestore(uid, doc.data()!);
      }
      return null;
    } catch (e) {
      debugPrint('fetchUserById error: $e');
      return null;
    }
  }

  // ── Increment Methods ─────────────────────────────────────
  Future<void> incrementTotalSales(String uid) async {
    await _firestore.collection('users').doc(uid).update({
      'totalSales': FieldValue.increment(1),
    });
  }

  Future<void> incrementTotalListings(String uid) async {
    await _firestore.collection('users').doc(uid).update({
      'totalListings': FieldValue.increment(1),
    });
  }

  // ── Rating ───────────────────────────────────────────────
  Future<void> rateUser(String uid, double rating) async {
    // Kullanıcının mevcut rating bilgisini al
    final doc = await _firestore.collection('users').doc(uid).get();
    if (!doc.exists) return;

    final data = doc.data()!;
    final currentRating = (data['rating'] as num?)?.toDouble() ?? 0.0;
    final totalRatings = (data['totalRatings'] as num?)?.toInt() ?? 0;

    // Yeni ortalama rating hesapla
    final newTotalRatings = totalRatings + 1;
    final newRating = ((currentRating * totalRatings) + rating) / newTotalRatings;

    // Güncelle
    await _firestore.collection('users').doc(uid).update({
      'rating': newRating,
      'totalRatings': newTotalRatings,
    });
  }

  Future<UserModel> _fetchUserModel(String uid) async {
    final doc = await _firestore.collection('users').doc(uid).get();
    if (doc.exists) {
      return UserModel.fromFirestore(uid, doc.data()!);
    }
    // Firestore kaydı yoksa (edge-case): Auth bilgileriyle minimal model döndür
    final user = _auth.currentUser!;
    return UserModel(
      uid: uid,
      name: user.displayName ?? '',
      email: user.email ?? '',
      phone: '',
      photoUrl: user.photoURL,
    );
  }
}
