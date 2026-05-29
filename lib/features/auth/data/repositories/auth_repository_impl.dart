// lib/features/auth/data/repositories/auth_repository_impl.dart

import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/i_auth_repository.dart';
import '../data_sources/firebase_auth_data_source.dart';

class AuthRepositoryImpl implements IAuthRepository {
  final FirebaseAuthDataSource _dataSource;

  const AuthRepositoryImpl(this._dataSource);

  @override
  Stream<UserEntity?> authStateChanges() => _dataSource.authStateChanges();

  @override
  Future<UserEntity> signInWithEmail(String email, String password) =>
      _dataSource.signInWithEmail(email, password);

  @override
  Future<UserEntity> signUp({
    required String name,
    required String email,
    required String password,
    required String phone,
  }) =>
      _dataSource.signUp(
        name: name,
        email: email,
        password: password,
        phone: phone,
      );

  @override
  Future<void> signOut() => _dataSource.signOut();

  @override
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
  }) =>
      _dataSource.updateProfile(
        uid: uid,
        name: name,
        phone: phone,
        city: city,
        district: district,
        neighborhood: neighborhood,
        lat: lat,
        lng: lng,
        fullAddress: fullAddress,
        photoUrl: photoUrl,
      );

  @override
  Future<void> incrementTotalSales(String uid) =>
      _dataSource.incrementTotalSales(uid);

  @override
  Future<void> incrementTotalListings(String uid) =>
      _dataSource.incrementTotalListings(uid);

  @override
  Future<void> rateUser(String uid, double rating) =>
      _dataSource.rateUser(uid, rating);

  @override
  Future<UserEntity?> fetchUserById(String uid) => _dataSource.fetchUserById(uid);
}
