// lib/features/auth/presentation/providers/auth_provider.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../data/data_sources/firebase_auth_data_source.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../data/models/user_model.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/i_auth_repository.dart';

// ── Repository providers ──────────────────────────────────
final _authDataSourceProvider = Provider<FirebaseAuthDataSource>(
  (_) => FirebaseAuthDataSource(),
);

final authRepositoryProvider = Provider<IAuthRepository>(
  (ref) => AuthRepositoryImpl(ref.watch(_authDataSourceProvider)),
);

// ── Auth state stream ─────────────────────────────────────
/// Anlık oturum durumu: null → giriş yok, UserEntity → giriş var.
final authStateProvider = StreamProvider<UserEntity?>(
  (ref) => ref.watch(authRepositoryProvider).authStateChanges(),
);

final userProvider = FutureProvider.family<UserEntity?, String>(
  (ref, uid) => ref.watch(authRepositoryProvider).fetchUserById(uid),
);

final userStreamProvider = StreamProvider.family<UserEntity?, String>((ref, uid) {
  return FirebaseFirestore.instance.collection('users').doc(uid).snapshots().map((doc) {
    if (doc.exists) {
      return UserModel.fromFirestore(uid, doc.data()!);
    }
    return null;
  });
});

// ── Auth notifier ─────────────────────────────────────────
sealed class AuthState {}
class AuthInitial extends AuthState {}
class AuthLoading extends AuthState {}
class AuthSuccess extends AuthState {
  final UserEntity user;
  AuthSuccess(this.user);
}
class AuthError extends AuthState {
  final String message;
  AuthError(this.message);
}

class AuthNotifier extends StateNotifier<AuthState> {
  final IAuthRepository _repo;
  AuthNotifier(this._repo) : super(AuthInitial());

  Future<void> signIn(String email, String password) async {
    state = AuthLoading();
    try {
      final user = await _repo.signInWithEmail(email, password);
      state = AuthSuccess(user);
    } catch (e) {
      state = AuthError(_mapError(e));
    }
  }

  Future<void> signUp({
    required String name,
    required String email,
    required String password,
    required String phone,
  }) async {
    state = AuthLoading();
    try {
      final user = await _repo.signUp(
        name: name,
        email: email,
        password: password,
        phone: phone,
      );
      state = AuthSuccess(user);
    } catch (e) {
      state = AuthError(_mapError(e));
    }
  }

  Future<void> signOut() async {
    await _repo.signOut();
    state = AuthInitial();
  }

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
    await _repo.updateProfile(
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
  }

  Future<void> rateUser(String uid, double rating) async {
    await _repo.rateUser(uid, rating);
  }

  String _mapError(Object e) {
    final msg = e.toString();
    if (msg.contains('user-not-found') || msg.contains('wrong-password') || msg.contains('invalid-credential')) {
      return 'E-posta veya şifre hatalı.';
    }
    if (msg.contains('email-already-in-use')) {
      return 'Bu e-posta zaten kayıtlı.';
    }
    if (msg.contains('network-request-failed')) {
      return 'İnternet bağlantısını kontrol et.';
    }
    return 'Bir hata oluştu. Lütfen tekrar dene.';
  }
}

final authNotifierProvider = StateNotifierProvider<AuthNotifier, AuthState>(
  (ref) => AuthNotifier(ref.watch(authRepositoryProvider)),
);
