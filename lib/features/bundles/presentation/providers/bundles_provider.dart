// lib/features/bundles/presentation/providers/bundles_provider.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/data_sources/bundle_remote_data_source.dart';
import '../../data/repositories/bundle_repository_impl.dart';
import '../../domain/entities/bundle_entity.dart';
import '../../domain/repositories/i_bundle_repository.dart';
import '../../../listings/presentation/providers/listings_provider.dart';

// ── Repository providers ──────────────────────────────────
final _bundleDataSourceProvider = Provider<BundleRemoteDataSource>(
  (_) => BundleRemoteDataSource(),
);

final bundleRepositoryProvider = Provider<IBundleRepository>(
  (ref) => BundleRepositoryImpl(ref.watch(_bundleDataSourceProvider)),
);

// ── Bundles list (with global filters) ─────────────────────
final filteredBundlesProvider =
    FutureProvider.autoDispose<List<BundleEntity>>((ref) async {
  final repo = ref.watch(bundleRepositoryProvider);
  final filter = ref.watch(listingFilterProvider); // Ortak filtreyi kullanıyoruz

  List<BundleEntity> bundles;

  if (filter.isNearbyOnly && filter.userLocation != null) {
    bundles = await repo.getNearbyBundles(
      lat: filter.userLocation!.lat,
      lng: filter.userLocation!.lng,
    );
  } else {
    bundles = await repo.filterBundles(
      city: filter.city,
    );
  }

  // Arama filtresi
  final q = filter.searchQuery?.trim().toLowerCase();
  if (q != null && q.isNotEmpty) {
    return bundles
        .where((b) =>
            b.title.toLowerCase().contains(q) ||
            b.description.toLowerCase().contains(q) ||
            b.locationLabel.toLowerCase().contains(q) ||
            b.items.any((item) => item.title.toLowerCase().contains(q) || item.category.toLowerCase().contains(q)))
        .toList();
  }
  return bundles;
});

// ── Nearby bundles ───────────────────────────────────────
final nearbyBundlesProvider =
    FutureProvider.family<List<BundleEntity>, ({double lat, double lng})>(
  (ref, coords) => ref.watch(bundleRepositoryProvider).getNearbyBundles(
        lat: coords.lat,
        lng: coords.lng,
      ),
);

// ── Single bundle ────────────────────────────────────────
final bundleByIdProvider =
    FutureProvider.family.autoDispose<BundleEntity?, String>(
  (ref, id) => ref.watch(bundleRepositoryProvider).getBundleById(id),
);

// ── User bundles ─────────────────────────────────────────
final userBundlesProvider =
    FutureProvider.family.autoDispose<List<BundleEntity>, String>(
  (ref, uid) =>
      ref.watch(bundleRepositoryProvider).fetchUserBundles(uid),
);
