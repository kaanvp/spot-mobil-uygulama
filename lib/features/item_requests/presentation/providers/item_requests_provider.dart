// lib/features/item_requests/presentation/providers/item_requests_provider.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/data_sources/item_request_remote_data_source.dart';
import '../../data/repositories/item_request_repository_impl.dart';
import '../../domain/entities/item_request_entity.dart';
import '../../domain/repositories/i_item_request_repository.dart';
import '../../../listings/presentation/providers/listings_provider.dart';

// ── Repository providers ──────────────────────────────────
final _itemRequestDataSourceProvider = Provider<ItemRequestRemoteDataSource>(
  (_) => ItemRequestRemoteDataSource(),
);

final itemRequestRepositoryProvider = Provider<IItemRequestRepository>(
  (ref) => ItemRequestRepositoryImpl(ref.watch(_itemRequestDataSourceProvider)),
);

// ── Requests list (with global filters) ────────────────────
final filteredRequestsProvider =
    FutureProvider.autoDispose<List<ItemRequestEntity>>((ref) async {
  final repo = ref.watch(itemRequestRepositoryProvider);
  final filter = ref.watch(listingFilterProvider);

  List<ItemRequestEntity> requests;

  if (filter.isNearbyOnly && filter.userLocation != null) {
    requests = await repo.getNearbyRequests(
      lat: filter.userLocation!.lat,
      lng: filter.userLocation!.lng,
    );
  } else {
    requests = await repo.filterRequests(
      city: filter.city,
      category: filter.category,
    );
  }

  // Category filter (nearby için de uygula)
  if (filter.category != null && filter.category!.isNotEmpty) {
    requests = requests
        .where((r) => r.category.toLowerCase() == filter.category!.toLowerCase())
        .toList();
  }

  // Search filter
  final q = filter.searchQuery?.trim().toLowerCase();
  if (q != null && q.isNotEmpty) {
    return requests
        .where((r) =>
            r.title.toLowerCase().contains(q) ||
            r.description.toLowerCase().contains(q) ||
            r.locationLabel.toLowerCase().contains(q))
        .toList();
  }
  return requests;
});

// ── Nearby requests ───────────────────────────────────────
final nearbyRequestsProvider =
    FutureProvider.family<List<ItemRequestEntity>, ({double lat, double lng})>(
  (ref, coords) => ref.watch(itemRequestRepositoryProvider).getNearbyRequests(
        lat: coords.lat,
        lng: coords.lng,
      ),
);

// ── Single request ────────────────────────────────────────
final requestByIdProvider =
    FutureProvider.family.autoDispose<ItemRequestEntity?, String>(
  (ref, id) => ref.watch(itemRequestRepositoryProvider).getRequestById(id),
);

// ── User requests ─────────────────────────────────────────
final userRequestsProvider =
    FutureProvider.family.autoDispose<List<ItemRequestEntity>, String>(
  (ref, uid) =>
      ref.watch(itemRequestRepositoryProvider).fetchUserRequests(uid),
);
