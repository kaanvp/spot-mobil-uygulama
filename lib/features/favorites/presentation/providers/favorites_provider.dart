import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../features/auth/presentation/providers/auth_provider.dart';
import '../../../../features/auth/domain/entities/user_entity.dart';
import '../../data/data_sources/favorites_remote_data_source.dart';
import '../../../../features/listings/domain/entities/listing_entity.dart';
import '../../../../features/listings/presentation/providers/listings_provider.dart';

final favoritesDataSourceProvider = Provider((ref) => FavoritesRemoteDataSource());

// Favori id'lerini takip eden stream
final userFavoritesProvider = StreamProvider<List<String>>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return Stream.value([]);
  
  final dataSource = ref.watch(favoritesDataSourceProvider);
  return dataSource.getUserFavoritesStream(user.uid);
});

// Favori ilanların listesini getiren provider
final favoriteListingsProvider = FutureProvider<List<ListingEntity>>((ref) async {
  final favIdsAsync = ref.watch(userFavoritesProvider);
  
  if (favIdsAsync.isLoading) {
    return [];
  }
  
  final favIds = favIdsAsync.value ?? [];
  if (favIds.isEmpty) return [];

  final repository = ref.read(listingRepositoryProvider);
  return repository.getListingsByIds(favIds);
});

class FavoritesNotifier extends StateNotifier<void> {
  final Ref ref;
  
  FavoritesNotifier(this.ref) : super(null);

  Future<void> toggleFavorite(String listingId) async {
    final user = ref.read(authStateProvider).value;
    if (user == null) return;

    final dataSource = ref.read(favoritesDataSourceProvider);
    await dataSource.toggleFavorite(user.uid, listingId);
  }
}

final favoritesNotifierProvider = StateNotifierProvider<FavoritesNotifier, void>((ref) {
  // Kullanıcı değiştiğinde notifier'ı yeniden oluştur
  ref.listen(authStateProvider, (AsyncValue<UserEntity?>? prev, AsyncValue<UserEntity?> next) {
    final prevUid = prev?.value?.uid;
    final nextUid = next.value?.uid;
    if (prevUid != nextUid) {
      ref.invalidateSelf();
    }
  });

  return FavoritesNotifier(ref);
});
