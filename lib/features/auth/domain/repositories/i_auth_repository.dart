// lib/features/auth/domain/repositories/i_auth_repository.dart

import '../entities/user_entity.dart';

abstract interface class IAuthRepository {
  /// Cihazda aktif oturumu anlık takip eder.
  Stream<UserEntity?> authStateChanges();

  /// E-posta + şifre ile giriş yapar.
  Future<UserEntity> signInWithEmail(String email, String password);

  /// Yeni kullanıcı oluşturur; ek bilgileri Firestore'a yazar.
  Future<UserEntity> signUp({
    required String name,
    required String email,
    required String password,
    required String phone,
  });

  /// Kullanıcı profilini günceller.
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
  });

  /// Kullanıcının satış sayısını artırır.
  Future<void> incrementTotalSales(String uid);

  /// Kullanıcının toplam ilan sayısını artırır.
  Future<void> incrementTotalListings(String uid);

  /// Kullanıcıyı puanlar (rating'i günceller).
  Future<void> rateUser(String uid, double rating);

  /// Oturumu kapatır.
  Future<void> signOut();

  /// Belirli bir UID'ye sahip kullanıcıyı getirir.
  Future<UserEntity?> fetchUserById(String uid);
}
