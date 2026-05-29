// lib/features/listings/presentation/providers/listings_provider.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/data_sources/listing_remote_data_source.dart';
import '../../data/repositories/listing_repository_impl.dart';
import '../../domain/entities/listing_entity.dart';
import '../../domain/repositories/i_listing_repository.dart';

// ── Repository providers ──────────────────────────────────
final _listingDataSourceProvider = Provider<ListingRemoteDataSource>(
  (_) => ListingRemoteDataSource(),
);

final listingRepositoryProvider = Provider<IListingRepository>(
  (ref) => ListingRepositoryImpl(ref.watch(_listingDataSourceProvider)),
);

// ── Filter state ──────────────────────────────────────────
class ListingFilter {
  final String? city;
  final String? category;
  final String? searchQuery;
  final bool isNearbyOnly;
  final ({double lat, double lng})? userLocation;

  const ListingFilter({
    this.city,
    this.category,
    this.searchQuery,
    this.isNearbyOnly = false,
    this.userLocation,
  });

  ListingFilter copyWith({
    String? city,
    String? category,
    bool clearCategory = false,
    String? searchQuery,
    bool clearSearchQuery = false,
    bool? isNearbyOnly,
    ({double lat, double lng})? userLocation,
  }) {
    return ListingFilter(
      city: city ?? this.city,
      category: clearCategory ? null : (category ?? this.category),
      searchQuery: clearSearchQuery ? null : (searchQuery ?? this.searchQuery),
      isNearbyOnly: isNearbyOnly ?? this.isNearbyOnly,
      userLocation: userLocation ?? this.userLocation,
    );
  }

  ListingFilter clear() => const ListingFilter();
}

final listingFilterProvider =
    StateProvider<ListingFilter>((ref) => const ListingFilter());

// ── Listings list ─────────────────────────────────────────
final filteredListingsProvider =
    FutureProvider.autoDispose<List<ListingEntity>>((ref) async {
  final repo = ref.watch(listingRepositoryProvider);
  final filter = ref.watch(listingFilterProvider);

  List<ListingEntity> listings;

  if (filter.isNearbyOnly && filter.userLocation != null) {
    listings = await repo.getNearbyListings(
      lat: filter.userLocation!.lat,
      lng: filter.userLocation!.lng,
    );
  } else {
    listings = await repo.filterListings(
      city: filter.city,
      category: filter.category,
    );
  }

  // Category filter uygula (nearby durumunda da)
  if (filter.category != null && filter.category!.isNotEmpty) {
    listings = listings
        .where((l) => l.category.toLowerCase() == filter.category!.toLowerCase())
        .toList();
  }

  final q = filter.searchQuery?.trim().toLowerCase();
  if (q != null && q.isNotEmpty) {
    return listings
        .where((l) =>
            l.title.toLowerCase().contains(q) ||
            l.description.toLowerCase().contains(q) ||
            l.category.toLowerCase().contains(q) ||
            l.locationLabel.toLowerCase().contains(q))
        .toList();
  }
  return listings;
});

// ── Nearby listings ───────────────────────────────────────
final nearbyListingsProvider =
    FutureProvider.family<List<ListingEntity>, ({double lat, double lng})>(
  (ref, coords) => ref.watch(listingRepositoryProvider).getNearbyListings(
        lat: coords.lat,
        lng: coords.lng,
      ),
);

// ── Single listing ────────────────────────────────────────
final listingByIdProvider =
    FutureProvider.family.autoDispose<ListingEntity?, String>(
  (ref, id) => ref.watch(listingRepositoryProvider).getListingById(id),
);

// ── User listings ─────────────────────────────────────────
final userListingsProvider =
    FutureProvider.family.autoDispose<List<ListingEntity>, String>(
  (ref, uid) =>
      ref.watch(listingRepositoryProvider).fetchUserActiveListings(uid),
);
