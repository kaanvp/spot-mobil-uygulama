// lib/features/home/presentation/screens/home_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/router/app_router.dart';
import '../../../../shared/widgets/listing_grid_card.dart';
import '../../../../shared/widgets/quick_sale_card.dart';
import '../../../../shared/widgets/bundle_card.dart';
import '../../../../shared/widgets/item_request_card.dart';
import '../../../listings/presentation/providers/listings_provider.dart';
import '../../../bundles/presentation/providers/bundles_provider.dart';
import '../../../item_requests/presentation/providers/item_requests_provider.dart';
import '../../../notifications/presentation/screens/notifications_screen.dart';
import '../../../notifications/presentation/providers/notifications_provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: AppColors.headerBg,
      body: Column(
        children: [
          _HomeHeader(
            onSearch: (query) {
              final current = ref.read(listingFilterProvider);
              ref.read(listingFilterProvider.notifier).state =
                  current.copyWith(
                searchQuery: query.isEmpty ? null : query,
                clearSearchQuery: query.isEmpty,
              );
              if (query.isNotEmpty) context.go(AppRoutes.listings);
            },
          ),
          Expanded(
            child: Container(
              decoration: const BoxDecoration(
                color: AppColors.pageBg,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(bottom: 100),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _CategoryChipsRow(),
                      _QuickSalesSection(),
                      _BundlesSection(),
                      _RequestsSection(),
                      _NearbyListingsSection(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Header ───────────────────────────────────────────────
class _HomeHeader extends ConsumerWidget {
  final ValueChanged<String> onSearch;

  const _HomeHeader({required this.onSearch});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).value;
    final rawCity = user?.city;
    final city = (rawCity != null && rawCity.isNotEmpty) ? rawCity : 'Konum ayarlanmamış';

    return Container(
      color: AppColors.headerBg,
      padding: const EdgeInsets.fromLTRB(20, 52, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'İyi günler 👋',
                      style: AppTextStyles.headingOnDark,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.location_on, color: AppColors.primary, size: 16),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            city,
                            style: AppTextStyles.bodySecOnDark,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  _FavoritesButton(),
                  const SizedBox(width: 8),
                  _NotificationButton(),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          _SearchBar(onSubmitted: onSearch),
        ],
      ),
    );
  }
}

class _FavoritesButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push(AppRoutes.favorites),
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.1),
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.favorite_border, color: Colors.white, size: 22),
      ),
    );
  }
}

class _NotificationButton extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unreadCount = ref.watch(unreadNotificationsCountProvider);

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const NotificationsScreen()),
        );
      },
      child: Stack(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.notifications_outlined, color: Colors.white, size: 22),
          ),
          if (unreadCount > 0)
            Positioned(
              top: 8,
              right: 8,
              child: Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.headerBg, width: 1.5),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  final ValueChanged<String> onSubmitted;

  const _SearchBar({required this.onSubmitted});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: AppColors.headerBg2,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const SizedBox(width: 16),
          Icon(Icons.search, color: AppColors.primary, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              style: const TextStyle(color: Colors.white, fontSize: 14),
              onSubmitted: onSubmitted,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Neye ihtiyacın var?',
                hintStyle: TextStyle(
                  color: Colors.white.withValues(alpha: 0.5),
                  fontSize: 14,
                ),
                border: InputBorder.none,
                isDense: true,
                filled: false,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Kategoriler ──────────────────────────────────────────
class _CategoryChipsRow extends ConsumerStatefulWidget {
  @override
  ConsumerState<_CategoryChipsRow> createState() => _CategoryChipsRowState();
}

class _CategoryChipsRowState extends ConsumerState<_CategoryChipsRow> {
  int _selected = 0;

  final List<String> _categories = [
    'Tümü', 'Mobilya', 'Elektronik', 'Beyaz Eşya', 'Mutfak', 'Tekstil',
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 72,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        itemCount: _categories.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, i) {
          final isSelected = i == _selected;
          return GestureDetector(
            onTap: () {
              setState(() => _selected = i);
              final cat = i == 0 ? null : _categories[i];
              final current = ref.read(listingFilterProvider);
              ref.read(listingFilterProvider.notifier).state =
                  current.copyWith(
                category: cat,
                clearCategory: cat == null,
              );
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.primary : AppColors.surface,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: isSelected
                        ? AppColors.primary.withValues(alpha: 0.3)
                        : Colors.black.withValues(alpha: 0.06),
                    blurRadius: isSelected ? 8 : 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                _categories[i],
                style: TextStyle(
                  fontFamily: 'DMSans',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: isSelected ? Colors.white : AppColors.textSecondary,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// ─── Hızlı Satışlar ───────────────────────────────────────
class _QuickSalesSection extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final listingsAsync = ref.watch(filteredListingsProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Tüm İlanlar 🔥', style: AppTextStyles.sectionTitle),
              GestureDetector(
                onTap: () {
                  ref.read(listingFilterProvider.notifier).state =
                      const ListingFilter();
                  context.go(AppRoutes.listings);
                },
                child: Text(
                  'Tümünü Gör',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 200,
          child: listingsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, stack) => Center(child: Text('Hata: $err')),
            data: (listings) {
              if (listings.isEmpty) {
                return const Center(child: Text('Henüz ilan yok.'));
              }
              return ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: listings.length > 5 ? 5 : listings.length,
                separatorBuilder: (context, index) => const SizedBox(width: 12),
                itemBuilder: (context, i) => QuickSaleCard(item: listings[i]),
              );
            },
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}

// ─── Yakınındaki İlanlar ──────────────────────────────────
class _NearbyListingsSection extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateProvider);
    final userUid = authState.value?.uid;
    
    double lat = 38.4237;
    double lng = 27.1428;

    if (userUid != null) {
      final userStream = ref.watch(userStreamProvider(userUid));
      final user = userStream.value;
      if (user?.lat != null && user?.lng != null) {
        lat = user!.lat!;
        lng = user.lng!;
      }
    }

    final nearbyAsync = ref.watch(nearbyListingsProvider(
      (lat: lat, lng: lng),
    ));

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Yakınındaki İlanlar', style: AppTextStyles.sectionTitle),
              GestureDetector(
                onTap: () {
                  ref.read(listingFilterProvider.notifier).state = ListingFilter(
                    isNearbyOnly: true,
                    userLocation: (lat: lat, lng: lng),
                  );
                  context.go(AppRoutes.listings);
                },
                child: Text(
                  'Tümünü Gör',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          nearbyAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, stack) => Center(child: Text('Hata: $err')),
            data: (listings) {
              if (listings.isEmpty) {
                return const Center(child: Text('Yakınlarda ilan bulunamadı.'));
              }
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.78,
                ),
                itemCount: listings.length > 4 ? 4 : listings.length,
                itemBuilder: (context, i) => ListingGridCard(item: listings[i]),
              );
            },
          ),
        ],
      ),
    );
  }
}

// ─── Taşınma Paketleri ────────────────────────────────────
class _BundlesSection extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bundlesAsync = ref.watch(filteredBundlesProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Taşınma Paketleri 📦', style: AppTextStyles.sectionTitle),
              GestureDetector(
                onTap: () => context.go(AppRoutes.listings),
                child: Text('Tümünü Gör', style: TextStyle(color: AppColors.primary, fontSize: 13, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 220,
          child: bundlesAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, stack) => Center(child: Text('Hata: $err')),
            data: (bundles) {
              if (bundles.isEmpty) return const Center(child: Text('Henüz paket yok.'));
              return ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: bundles.length > 5 ? 5 : bundles.length,
                separatorBuilder: (context, index) => const SizedBox(width: 12),
                itemBuilder: (context, i) => BundleCard(bundle: bundles[i]),
              );
            },
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}

// ─── Eşya İstiyorum Talepleri ─────────────────────────────
class _RequestsSection extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final requestsAsync = ref.watch(filteredRequestsProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Eşya Arayanlar 🔍', style: AppTextStyles.sectionTitle),
              GestureDetector(
                onTap: () => context.go(AppRoutes.listings),
                child: Text('Tümünü Gör', style: TextStyle(color: AppColors.primary, fontSize: 13, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 150,
          child: requestsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, stack) => Center(child: Text('Hata: $err')),
            data: (requests) {
              if (requests.isEmpty) return const Center(child: Text('Henüz talep yok.'));
              return ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: requests.length > 5 ? 5 : requests.length,
                separatorBuilder: (context, index) => const SizedBox(width: 12),
                itemBuilder: (context, i) => SizedBox(width: 280, child: ItemRequestCard(request: requests[i])),
              );
            },
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}