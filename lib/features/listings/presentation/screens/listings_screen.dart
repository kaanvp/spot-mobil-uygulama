// lib/features/listings/presentation/screens/listings_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/router/app_router.dart';
import '../../domain/entities/listing_entity.dart';
import '../providers/listings_provider.dart';
import '../../../bundles/presentation/providers/bundles_provider.dart';
import '../../../item_requests/presentation/providers/item_requests_provider.dart';
import '../../../favorites/presentation/providers/favorites_provider.dart';
import '../../../../shared/widgets/map_pin_widgets.dart';
import '../../../../shared/widgets/bundle_card.dart';
import '../../../../shared/widgets/item_request_card.dart';

class ListingsScreen extends ConsumerStatefulWidget {
  const ListingsScreen({super.key});

  @override
  ConsumerState<ListingsScreen> createState() => _ListingsScreenState();
}

class _ListingsScreenState extends ConsumerState<ListingsScreen> {
  bool _isMapView = false;
  int _selectedTypeIndex = 0; // 0: Tümü, 1: İlanlar, 2: Paketler, 3: Talepler
  final MapController _mapController = MapController();
  final TextEditingController _searchController = TextEditingController();

  final List<String> _types = ['Tümü', 'İlanlar', 'Paketler', 'Talepler'];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final filter = ref.read(listingFilterProvider);
      if (filter.searchQuery != null) {
        _searchController.text = filter.searchQuery!;
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final listingsAsync = ref.watch(filteredListingsProvider);
    final bundlesAsync = ref.watch(filteredBundlesProvider);
    final requestsAsync = ref.watch(filteredRequestsProvider);

    return Scaffold(
      backgroundColor: AppColors.headerBg,
      body: Column(
        children: [
          _ListingsHeader(
            types: _types,
            selectedIndex: _selectedTypeIndex,
            isMapView: _isMapView,
            searchController: _searchController,
            onToggleView: () => setState(() => _isMapView = !_isMapView),
            onSearchChanged: (q) {
              final current = ref.read(listingFilterProvider);
              ref.read(listingFilterProvider.notifier).state = current.copyWith(
                searchQuery: q.isEmpty ? null : q,
                clearSearchQuery: q.isEmpty,
              );
            },
            onTypeSelected: (i) => setState(() => _selectedTypeIndex = i),
          ),
          Expanded(
            child: Container(
              decoration: const BoxDecoration(
                color: AppColors.pageBg,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                child: Builder(
                  builder: (context) {
                    if (listingsAsync.isLoading || bundlesAsync.isLoading || requestsAsync.isLoading) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (listingsAsync.hasError || bundlesAsync.hasError || requestsAsync.hasError) {
                      return const Center(child: Text('Veriler yüklenirken hata oluştu.'));
                    }

                    final listings = listingsAsync.value ?? [];
                    final bundles = bundlesAsync.value ?? [];
                    final requests = requestsAsync.value ?? [];

                    if (_isMapView) {
                      return _buildMapView(listings, bundles, requests);
                    } else {
                      return _buildListView(listings, bundles, requests);
                    }
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildListView(List<ListingEntity> listings, List<dynamic> bundles, List<dynamic> requests) {
    List<Widget> children = [];

    // 1. İlanlar
    if ((_selectedTypeIndex == 0 || _selectedTypeIndex == 1) && listings.isNotEmpty) {
      if (_selectedTypeIndex == 0) {
        children.add(const Padding(padding: EdgeInsets.fromLTRB(16, 16, 16, 8), child: Text('İlanlar', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold))));
      }
      children.add(
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(16, _selectedTypeIndex == 0 ? 0 : 16, 16, 16),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 0.65,
          ),
          itemCount: listings.length,
          itemBuilder: (context, i) => _ListingCard(item: listings[i]),
        ),
      );
    }

    // 2. Paketler
    if ((_selectedTypeIndex == 0 || _selectedTypeIndex == 2) && bundles.isNotEmpty) {
      if (_selectedTypeIndex == 0) {
        children.add(const Padding(padding: EdgeInsets.fromLTRB(16, 8, 16, 8), child: Text('Taşınma Paketleri', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold))));
      }
      children.add(
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(16, _selectedTypeIndex == 0 ? 0 : 16, 16, 16),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 0.75,
          ),
          itemCount: bundles.length,
          itemBuilder: (context, i) => BundleCard(bundle: bundles[i]),
        ),
      );
    }

    // 3. Talepler
    if ((_selectedTypeIndex == 0 || _selectedTypeIndex == 3) && requests.isNotEmpty) {
      if (_selectedTypeIndex == 0) {
        children.add(const Padding(padding: EdgeInsets.fromLTRB(16, 8, 16, 8), child: Text('Talepler', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold))));
      }
      children.add(
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(16, _selectedTypeIndex == 0 ? 0 : 16, 16, 16),
          itemCount: requests.length,
          separatorBuilder: (context, index) => const SizedBox(height: 12),
          itemBuilder: (context, i) => ItemRequestCard(request: requests[i]),
        ),
      );
    }

    if (children.isEmpty) {
      return const Center(child: Text('Sonuç bulunamadı.'));
    }

    return ListView(
      padding: const EdgeInsets.only(bottom: 100),
      children: children,
    );
  }

  Widget _buildMapView(List<ListingEntity> listings, List<dynamic> bundles, List<dynamic> requests) {
    final markers = <Marker>[];

    // Tekil İlanlar
    if (_selectedTypeIndex == 0 || _selectedTypeIndex == 1) {
      markers.addAll(listings.map((l) => Marker(
        point: LatLng(l.lat, l.lng),
        width: 60, height: 80,
        child: GestureDetector(
          onTap: () => context.push('${AppRoutes.listings}/${l.id}'),
          child: Column(
            children: [
              SingleListingPin(imageUrl: l.imageUrls.isNotEmpty ? l.imageUrls.first : '', size: 45),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(4)),
                child: Text('₺${l.price.toInt()}', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      )));
    }

    // Paketler (Bundles)
    if (_selectedTypeIndex == 0 || _selectedTypeIndex == 2) {
      markers.addAll(bundles.map((b) => Marker(
        point: LatLng(b.lat, b.lng),
        width: 70, height: 90,
        child: GestureDetector(
          onTap: () => context.push('${AppRoutes.bundleDetail.replaceAll(':id', '')}${b.id}'),
          child: Column(
            children: [
              BundlePin(imageUrl: b.coverImageUrl, itemCount: b.activeItemCount, size: 55),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                decoration: BoxDecoration(color: AppColors.warning, borderRadius: BorderRadius.circular(4)),
                child: Text('₺${b.totalPrice.toInt()}', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      )));
    }

    // Talepler (Requests)
    if (_selectedTypeIndex == 0 || _selectedTypeIndex == 3) {
      markers.addAll(requests.map((r) => Marker(
        point: LatLng(r.lat, r.lng),
        width: 80, height: 70,
        child: GestureDetector(
          onTap: () => context.push('${AppRoutes.itemRequestDetail.replaceAll(':id', '')}${r.id}'),
          child: Column(
            children: [
              ItemRequestPin(category: r.category, size: 40),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(color: const Color(0xFF4A90D9), borderRadius: BorderRadius.circular(4)),
                child: const Text('Arıyor', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      )));
    }

    final initialPos = listings.isNotEmpty ? LatLng(listings.first.lat, listings.first.lng) : const LatLng(38.4237, 27.1428);

    return FlutterMap(
      mapController: _mapController,
      options: MapOptions(initialCenter: initialPos, initialZoom: 12),
      children: [
        TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', userAgentPackageName: 'com.example.spot_mobil_proje'),
        MarkerLayer(markers: markers),
      ],
    );
  }
}

// ─── Header ───────────────────────────────────────────────
class _ListingsHeader extends StatelessWidget {
  final List<String> types;
  final int selectedIndex;
  final ValueChanged<int> onTypeSelected;
  final bool isMapView;
  final VoidCallback onToggleView;
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;

  const _ListingsHeader({
    required this.types,
    required this.selectedIndex,
    required this.onTypeSelected,
    required this.isMapView,
    required this.onToggleView,
    required this.searchController,
    required this.onSearchChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.headerBg,
      padding: const EdgeInsets.fromLTRB(20, 52, 20, 16),
      child: Column(
        children: [
          Row(
            children: [
              Text('Keşfet', style: AppTextStyles.headingOnDark),
              const Spacer(),
              GestureDetector(
                onTap: onToggleView,
                child: Container(
                  width: 40, height: 40,
                  decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(10)),
                  child: Icon(isMapView ? Icons.grid_view : Icons.map_rounded, color: AppColors.primary, size: 20),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Search
          Container(
            height: 48,
            decoration: BoxDecoration(color: AppColors.headerBg2, borderRadius: BorderRadius.circular(12)),
            child: Row(
              children: [
                const SizedBox(width: 16),
                Icon(Icons.search, color: AppColors.primary, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: searchController,
                    onChanged: onSearchChanged,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                    decoration: InputDecoration(
                      hintText: 'Ara...', hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 14),
                      border: InputBorder.none, isDense: true, filled: false,
                    ),
                  ),
                ),
                if (searchController.text.isNotEmpty)
                  GestureDetector(
                    onTap: () { searchController.clear(); onSearchChanged(''); },
                    child: Padding(padding: const EdgeInsets.only(right: 12), child: Icon(Icons.close, color: Colors.white.withValues(alpha: 0.5), size: 18)),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Filter chips
          SizedBox(
            height: 38,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: types.length,
              separatorBuilder: (context, index) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                final isSelected = i == selectedIndex;
                return GestureDetector(
                  onTap: () => onTypeSelected(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(color: isSelected ? AppColors.primary : AppColors.headerBg2, borderRadius: BorderRadius.circular(12)),
                    alignment: Alignment.center,
                    child: Text(types[i], style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: isSelected ? Colors.white : AppColors.textSecOnDark)),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Listing Card ─────────────────────────────────────────
class _ListingCard extends ConsumerWidget {
  final ListingEntity item;
  const _ListingCard({required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favIdsAsync = ref.watch(userFavoritesProvider);
    final favIds = favIdsAsync.valueOrNull ?? [];
    final isFavorited = favIds.contains(item.id);

    return GestureDetector(
      onTap: () => context.push('${AppRoutes.listings}/${item.id}'),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface, borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.07), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: item.imageUrls.isNotEmpty ? Image.network(item.imageUrls.first, fit: BoxFit.cover) : Container(color: Colors.grey[300]),
                  ),
                ),
                Positioned(
                  top: 8, right: 8,
                  child: GestureDetector(
                    onTap: () => ref.read(favoritesNotifierProvider.notifier).toggleFavorite(item.id),
                    child: Container(
                      width: 30, height: 30, decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.85), shape: BoxShape.circle),
                      child: Icon(isFavorited ? Icons.favorite : Icons.favorite_border, size: 16, color: isFavorited ? AppColors.primary : AppColors.textHint),
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.title, style: const TextStyle(color: Color(0xFF1A1A2E), fontSize: 13, fontWeight: FontWeight.w700), maxLines: 1, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 4),
                  Text('₺${item.price}', style: const TextStyle(color: AppColors.primary, fontSize: 15, fontWeight: FontWeight.w700, fontFamily: 'DMSans')),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.location_on, size: 11, color: AppColors.textSecondary),
                      const SizedBox(width: 2),
                      Expanded(child: Text(item.locationLabel, style: const TextStyle(color: AppColors.textSecondary, fontSize: 11), maxLines: 1, overflow: TextOverflow.ellipsis)),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
