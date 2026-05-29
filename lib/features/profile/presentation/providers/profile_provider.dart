// lib/features/profile/presentation/providers/profile_provider.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../listings/presentation/providers/listings_provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../auth/domain/entities/user_entity.dart';

// ── Aktif kullanıcı profili ───────────────────────────────
/// authStateProvider'dan gelen anlık kullanıcı bilgisini expose eder.
final currentUserProvider = Provider<UserEntity?>((ref) {
  final authAsync = ref.watch(authStateProvider);
  return authAsync.valueOrNull;
});

// ── Kullanıcının kendi ilanları ───────────────────────────
final myListingsProvider = FutureProvider.autoDispose((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return [];
  return ref
      .watch(listingRepositoryProvider)
      .fetchUserActiveListings(user.uid);
});

// ── Satıcı puanlama ───────────────────────────────────────
/// (İsteğe bağlı) — Firestore'daki seller dokümanının rating alanını günceller.
Future<void> rateSeller({
  required String sellerId,
  required double ratingScore,
  required ref,
}) async {
  // Firestore transaction ile ortalama puan güncelleme
  // (Bu işlem listing_remote_data_source veya ayrı bir UserRemoteDataSource'a taşınabilir)
  // Şimdilik placeholder — ileride genişletilecek
}
