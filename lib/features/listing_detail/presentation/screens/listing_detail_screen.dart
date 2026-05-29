// lib/features/listing_detail/presentation/screens/listing_detail_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/network/whatsapp_launcher.dart';
import '../../../listings/domain/entities/listing_entity.dart';
import '../../../listings/presentation/providers/listings_provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../messages/presentation/providers/messages_provider.dart';
import '../../../../shared/widgets/user_avatar.dart';

import '../../../favorites/presentation/providers/favorites_provider.dart';

class ListingDetailScreen extends ConsumerStatefulWidget {
  final String listingId;
  const ListingDetailScreen({
    super.key,
    required this.listingId,
  });

  @override
  ConsumerState<ListingDetailScreen> createState() => _ListingDetailScreenState();
}

class _ListingDetailScreenState extends ConsumerState<ListingDetailScreen> {

  @override
  Widget build(BuildContext context) {
    // Status bar beyaz ikonlar
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);

    final listingAsync = ref.watch(listingByIdProvider(widget.listingId));
    final favIdsAsync = ref.watch(userFavoritesProvider);
    final favIds = favIdsAsync.valueOrNull ?? [];
    final isFavorited = favIds.contains(widget.listingId);

    return Scaffold(
      backgroundColor: Colors.white,
      extendBodyBehindAppBar: true,
      body: listingAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Hata: $err')),
        data: (listing) {
          if (listing == null) {
            return const Center(child: Text('İlan bulunamadı!'));
          }

          return Stack(
            children: [
              SingleChildScrollView(
                child: Column(
                  children: [
                    _PhotoSection(
                      imageUrls: listing.imageUrls,
                      isFavorited: isFavorited,
                      onFavoriteTap: () {
                        ref.read(favoritesNotifierProvider.notifier).toggleFavorite(listing.id);
                      },
                      onBackTap: () => Navigator.pop(context),
                    ),
                    _ContentSection(listing: listing),
                    // Bottom bar için boşluk
                    const SizedBox(height: 90),
                  ],
                ),
              ),
              // Fixed bottom bar
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: _BottomActionBar(listing: listing),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ─── Photo Section ────────────────────────────────────────
class _PhotoSection extends StatefulWidget {
  final List<String> imageUrls;
  final bool isFavorited;
  final VoidCallback onFavoriteTap;
  final VoidCallback onBackTap;

  const _PhotoSection({
    required this.imageUrls,
    required this.isFavorited,
    required this.onFavoriteTap,
    required this.onBackTap,
  });

  @override
  State<_PhotoSection> createState() => _PhotoSectionState();
}

class _PhotoSectionState extends State<_PhotoSection> {
  int _currentPage = 0;

  void _openFullScreen(int initialIndex) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _FullScreenImageViewer(
          imageUrls: widget.imageUrls,
          initialIndex: initialIndex,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final totalPhotos = widget.imageUrls.isEmpty ? 1 : widget.imageUrls.length;

    return SizedBox(
      height: 350,
      child: Stack(
        children: [
          // Fotoğraf Slider
          Positioned.fill(
            child: widget.imageUrls.isEmpty
                ? Container(color: Colors.grey[300], child: const Icon(Icons.image, size: 50, color: Colors.white))
                : PageView.builder(
                    itemCount: widget.imageUrls.length,
                    onPageChanged: (index) => setState(() => _currentPage = index),
                    itemBuilder: (context, index) {
                      return GestureDetector(
                        onTap: () => _openFullScreen(index),
                        child: Hero(
                          tag: 'listing_image_$index',
                          child: Image.network(
                            widget.imageUrls[index],
                            fit: BoxFit.cover,
                            loadingBuilder: (context, child, loadingProgress) {
                              if (loadingProgress == null) return child;
                              return Container(
                                color: Colors.grey[200],
                                child: const Center(child: CircularProgressIndicator()),
                              );
                            },
                          ),
                        ),
                      );
                    },
                  ),
          ),
          // Alt gradient
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.transparent,
                      AppColors.headerBg.withValues(alpha: 0.7),
                    ],
                    stops: const [0.0, 0.5, 1.0],
                  ),
                ),
              ),
            ),
          ),
          // Geri butonu
          Positioned(
            top: 52,
            left: 16,
            child: _CircleButton(
              onTap: widget.onBackTap,
              child: const Icon(
                Icons.arrow_back,
                color: Colors.white,
                size: 22,
              ),
            ),
          ),
          // Sağ butonlar
          Positioned(
            top: 52,
            right: 16,
            child: Row(
              children: [
                _CircleButton(
                  onTap: () {},
                  child: const Icon(
                    Icons.share_outlined,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 8),
                _CircleButton(
                  onTap: widget.onFavoriteTap,
                  child: Icon(
                    widget.isFavorited ? Icons.favorite : Icons.favorite_border,
                    color: widget.isFavorited ? AppColors.primary : Colors.white,
                    size: 20,
                  ),
                ),
              ],
            ),
          ),
          // Sayaç
          Positioned(
            bottom: 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 4,
              ),
              decoration: BoxDecoration(
                color: AppColors.headerBg2,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${_currentPage + 1}/$totalPhotos',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FullScreenImageViewer extends StatelessWidget {
  final List<String> imageUrls;
  final int initialIndex;

  const _FullScreenImageViewer({required this.imageUrls, required this.initialIndex});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(
            child: PageView.builder(
              itemCount: imageUrls.length,
              controller: PageController(initialPage: initialIndex),
              itemBuilder: (context, index) {
                return Hero(
                  tag: 'listing_image_$index',
                  child: InteractiveViewer(
                    minScale: 0.5,
                    maxScale: 4.0,
                    child: Image.network(
                      imageUrls[index],
                      fit: BoxFit.contain,
                    ),
                  ),
                );
              },
            ),
          ),
          Positioned(
            top: 52,
            left: 16,
            child: IconButton(
              icon: const Icon(Icons.close, color: Colors.white, size: 30),
              onPressed: () => Navigator.pop(context),
            ),
          ),
        ],
      ),
    );
  }
}

class _CircleButton extends StatelessWidget {
  final VoidCallback onTap;
  final Widget child;

  const _CircleButton({required this.onTap, required this.child});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppColors.headerBg.withValues(alpha: 0.6),
          shape: BoxShape.circle,
        ),
        child: child,
      ),
    );
  }
}

// ─── Content Section ──────────────────────────────────────
class _ContentSection extends StatelessWidget {
  final ListingEntity listing;
  
  const _ContentSection({required this.listing});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Başlık
          Text(
            listing.title,
            style: const TextStyle(
              color: Color(0xFF1A1A2E),
              fontSize: 20,
              fontWeight: FontWeight.w700,
              fontFamily: 'PlusJakartaSans',
              height: 1.3,
            ),
          ),
          const SizedBox(height: 8),
          // Fiyat
          Text(
            '₺${listing.price}',
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 26,
              fontWeight: FontWeight.w700,
              fontFamily: 'DMSans',
            ),
          ),
          const SizedBox(height: 16),
          // Etiketler
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _Chip(listing.category),
            ],
          ),
          const SizedBox(height: 20),
          const Divider(color: Color(0xFFE5E7EB)),
          const SizedBox(height: 16),
          // Satıcı kartı
          _SellerCard(
            sellerId: listing.sellerId,
            sellerName: listing.sellerName,
            sellerPhotoUrl: listing.sellerPhotoUrl,
          ),
          const SizedBox(height: 20),
          const Divider(color: Color(0xFFE5E7EB)),
          const SizedBox(height: 16),
          // Açıklama
          const Text(
            'Açıklama',
            style: TextStyle(
              color: Color(0xFF1A1A2E),
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            listing.description,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 14,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 20),
          const Divider(color: Color(0xFFE5E7EB)),
          const SizedBox(height: 16),
          // Konum
          const Text(
            'Konum',
            style: TextStyle(
              color: Color(0xFF1A1A2E),
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          _LocationCard(
            city: listing.city,
            district: listing.district,
            neighborhood: listing.neighborhood,
            street: listing.street,
            fullAddress: listing.fullAddress,
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  const _Chip(this.label);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.primaryBg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Color(0xFF008F7A),
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _SellerInfoSheet extends ConsumerWidget {
  final dynamic seller;
  final String fallbackName;
  final String? fallbackPhotoUrl;

  const _SellerInfoSheet({
    required this.seller,
    required this.fallbackName,
    this.fallbackPhotoUrl,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final listingsAsync = ref.watch(userListingsProvider(seller.uid));
    final activeListingsCount = listingsAsync.maybeWhen(
      data: (listings) => listings.length.toString(),
      orElse: () => '-',
    );

    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          UserAvatar(photoUrl: seller.photoUrl ?? fallbackPhotoUrl, radius: 40),
          const SizedBox(height: 16),
          Text(seller.name.isNotEmpty ? seller.name : fallbackName, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(seller.email ?? '', style: const TextStyle(color: Colors.grey)),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildStatColumn('Aktif İlan', activeListingsCount),
              _buildStatColumn('Satışlar', seller.totalSales.toString()),
              _buildStatColumn('Puan', seller.rating > 0 ? seller.rating.toStringAsFixed(1) : 'Yeni'),
            ],
          ),
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Kapat'),
            ),
          ),
          SizedBox(height: MediaQuery.of(context).padding.bottom),
        ],
      ),
    );
  }

  Widget _buildStatColumn(String label, String value) {
    return Column(
      children: [
        Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.primary)),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 13)),
      ],
    );
  }
}

class _SellerCard extends ConsumerWidget {
  final String sellerId;
  final String sellerName;
  final String? sellerPhotoUrl;
  const _SellerCard({required this.sellerId, required this.sellerName, this.sellerPhotoUrl});

  void _showSellerInfo(BuildContext context, WidgetRef ref, dynamic seller) {
    if (seller == null) return;
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => _SellerInfoSheet(
        seller: seller,
        fallbackName: sellerName,
        fallbackPhotoUrl: sellerPhotoUrl,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sellerAsync = ref.watch(userStreamProvider(sellerId));

    return InkWell(
      onTap: () => _showSellerInfo(context, ref, sellerAsync.value),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.pageBg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            sellerAsync.when(
              data: (seller) => UserAvatar(
                photoUrl: seller?.photoUrl ?? sellerPhotoUrl,
                radius: 24,
              ),
              loading: () => const Center(child: CircularProgressIndicator(strokeWidth: 2)),
              error: (_, _) => const UserAvatar(radius: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    sellerAsync.value?.name ?? sellerName,
                    style: const TextStyle(
                      color: Color(0xFF1A1A2E),
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(
                        Icons.star,
                        size: 14,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        (sellerAsync.value?.rating ?? 0) > 0 ? (sellerAsync.value?.rating ?? 0).toStringAsFixed(1) : 'Yeni Satıcı',
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if ((sellerAsync.value?.totalRatings ?? 0) > 0) ...[
                        const SizedBox(width: 4),
                        Text(
                          '(${sellerAsync.value!.totalRatings})',
                          style: const TextStyle(
                            color: Colors.grey,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right,
              color: AppColors.textHint,
            ),
          ],
        ),
      ),
    );
  }
}

class _LocationCard extends StatelessWidget {
  final String city;
  final String district;
  final String? neighborhood;
  final String? street;
  final String? fullAddress;

  const _LocationCard({
    required this.city,
    required this.district,
    this.neighborhood,
    this.street,
    this.fullAddress,
  });

  @override
  Widget build(BuildContext context) {
    final locationText = [street, neighborhood, district, city].where((e) => e != null && e.isNotEmpty).join(', ');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.pageBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.location_on,
              color: AppColors.primary,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  city,
                  style: const TextStyle(
                    color: Color(0xFF1A1A2E),
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  locationText,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
                if (fullAddress != null && fullAddress!.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    fullAddress!,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Bottom Action Bar ────────────────────────────────────
class _BottomActionBar extends ConsumerStatefulWidget {
  final ListingEntity listing;
  const _BottomActionBar({required this.listing});

  @override
  ConsumerState<_BottomActionBar> createState() => _BottomActionBarState();
}

class _BottomActionBarState extends ConsumerState<_BottomActionBar> {
  bool _loading = false;

  void _showMsg(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider).value;
    final isOwner = user?.uid == widget.listing.sellerId;

    return Container(
      padding: EdgeInsets.fromLTRB(20, 12, 20, MediaQuery.of(context).padding.bottom + 12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(top: BorderSide(color: AppColors.border)),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 12, offset: const Offset(0, -4)),
        ],
      ),
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : isOwner
              ? _ActionButton(label: 'İlanı Kaldır', isPrimary: false, icon: Icons.delete_outline, onTap: _deactivateListing)
              : Row(
                  children: [
                    Expanded(child: _ActionButton(label: 'Ara', isPrimary: false, icon: Icons.call, onTap: _callSeller)),
                    const SizedBox(width: 8),
                    Expanded(child: _ActionButton(label: 'Mesaj', isPrimary: false, icon: Icons.chat_bubble_outline, onTap: _startInAppChat)),
                    const SizedBox(width: 8),
                    Expanded(child: _ActionButton(label: 'WhatsApp', isPrimary: true, icon: Icons.send, onTap: _openWhatsApp)),
                  ],
                ),
    );
  }

  Future<void> _deactivateListing() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('İlanı Kaldır'),
        content: const Text('Bu ilanı yayından kaldırmak istediğinize emin misiniz?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Vazgeç')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), style: TextButton.styleFrom(foregroundColor: Colors.red), child: const Text('Kaldır')),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    setState(() => _loading = true);
    try {
      final repo = ref.read(listingRepositoryProvider);
      await repo.deactivateListing(widget.listing.id);
      ref.invalidate(filteredListingsProvider);
      ref.invalidate(listingByIdProvider(widget.listing.id));
      if (mounted) { _showMsg('İlan yayından kaldırıldı.'); Navigator.pop(context); }
    } catch (e) {
      if (mounted) _showMsg('Hata: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _startInAppChat() async {
    final user = ref.read(authStateProvider).value;
    if (user == null) { _showMsg('Mesaj göndermek için oturum açmalısınız.'); return; }
    if (user.uid == widget.listing.sellerId) { _showMsg('Kendi ilanınıza mesaj gönderemezsiniz.'); return; }
    setState(() => _loading = true);
    try {
      final dataSource = ref.read(realtimeDbDataSourceProvider);
      final roomId = await dataSource
          .createOrGetChatRoom(
            user.uid, widget.listing.sellerId,
            listingId: widget.listing.id, listingTitle: widget.listing.title,
            buyerName: user.name, sellerName: widget.listing.sellerName,
          )
          .timeout(const Duration(seconds: 10));
      if (mounted) context.push('/chat/$roomId');
    } catch (e) {
      if (mounted) _showMsg('Mesaj başlatılamadı: ${e.toString().replaceAll("Exception: ", "")}');
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _callSeller() async {
    final phone = widget.listing.sellerPhone;
    if (phone == null || phone.isEmpty) { _showMsg('Satıcı telefon numarası bulunamadı.'); return; }
    var f = phone.replaceAll(RegExp(r'[\s\-\(\)]'), '');
    if (!f.startsWith('+')) f = '+$f';
    try {
      final uri = Uri.parse('tel:$f');
      if (await canLaunchUrl(uri)) { await launchUrl(uri); }
      else { _showMsg('Arama başlatılamadı.'); }
    } catch (e) {
      _showMsg('Arama hatası: $e');
    }
  }

  Future<void> _openWhatsApp() async {
    final phone = widget.listing.sellerPhone;
    if (phone == null || phone.isEmpty) { _showMsg('Satıcı telefon numarası bulunamadı.'); return; }
    try {
      final ok = await WhatsAppLauncher.launch(phone: phone, text: 'Merhaba, "${widget.listing.title}" ilanınız hakkında bilgi almak istiyorum.');
      if (!ok) _showMsg('WhatsApp açılamadı. Cihazda WhatsApp yüklü olmayabilir.');
    } catch (e) {
      _showMsg('WhatsApp hatası: $e');
    }
  }
}

class _ActionButton extends StatelessWidget {
  final String label;
  final bool isPrimary;
  final IconData? icon;
  final VoidCallback onTap;

  const _ActionButton({
    required this.label,
    required this.isPrimary,
    this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 52,
        decoration: BoxDecoration(
          color: isPrimary ? AppColors.primary : AppColors.primaryBg,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                color: isPrimary ? Colors.white : AppColors.primary,
                size: 18,
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                color: isPrimary ? Colors.white : AppColors.primary,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}