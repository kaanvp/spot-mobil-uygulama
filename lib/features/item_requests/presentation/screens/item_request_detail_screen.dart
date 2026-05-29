// lib/features/item_requests/presentation/screens/item_request_detail_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timeago/timeago.dart' as timeago;
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/item_request_entity.dart';
import '../providers/item_requests_provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../../shared/widgets/user_avatar.dart';
import '../../../listings/presentation/providers/listings_provider.dart';

class ItemRequestDetailScreen extends ConsumerStatefulWidget {
  final String requestId;
  const ItemRequestDetailScreen({super.key, required this.requestId});

  @override
  ConsumerState<ItemRequestDetailScreen> createState() => _ItemRequestDetailScreenState();
}

class _ItemRequestDetailScreenState extends ConsumerState<ItemRequestDetailScreen> {
  IconData _getCategoryIcon(String category) {
    switch (category) {
      case 'Mobilya': return Icons.chair;
      case 'Elektronik': return Icons.devices;
      case 'Beyaz Eşya': return Icons.kitchen;
      case 'Mutfak': return Icons.restaurant;
      case 'Tekstil': return Icons.checkroom;
      default: return Icons.category;
    }
  }

  @override
  Widget build(BuildContext context) {
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.dark);

    final requestAsync = ref.watch(requestByIdProvider(widget.requestId));

    return Scaffold(
      backgroundColor: AppColors.pageBg,
      appBar: AppBar(
        backgroundColor: AppColors.headerBg,
        elevation: 0,
        title: const Text('Talep Detayı', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold)),
        leading: IconButton(icon: const Icon(Icons.arrow_back, color: Colors.white), onPressed: () => Navigator.pop(context)),
      ),
      body: requestAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Hata: $err')),
        data: (request) {
          if (request == null) return const Center(child: Text('Talep bulunamadı!'));

          return Stack(
            children: [
              SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Requester Card
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
                      child: Row(
                        children: [
                          UserAvatar(photoUrl: request.requesterPhotoUrl, radius: 24),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(request.requesterName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                Text(timeago.format(request.createdAt, locale: 'tr'), style: const TextStyle(color: AppColors.textHint, fontSize: 13)),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(color: const Color(0xFF4A90D9).withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                            child: const Text('Arıyor', style: TextStyle(color: Color(0xFF4A90D9), fontWeight: FontWeight.bold, fontSize: 12)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    // Request Details
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(_getCategoryIcon(request.category), color: const Color(0xFF4A90D9), size: 24),
                              const SizedBox(width: 8),
                              Text(request.category, style: const TextStyle(color: Color(0xFF4A90D9), fontWeight: FontWeight.bold, fontSize: 14)),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Text(request.title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                          const SizedBox(height: 12),
                          Text(request.description, style: const TextStyle(fontSize: 15, color: AppColors.textSecondary, height: 1.5)),
                          const SizedBox(height: 20),
                          const Divider(),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              const Icon(Icons.location_on, color: AppColors.textSecondary, size: 20),
                              const SizedBox(width: 8),
                              Expanded(child: Text(request.locationLabel, style: const TextStyle(color: AppColors.textPrimary, fontSize: 14))),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              const Icon(Icons.my_location, color: AppColors.textSecondary, size: 20),
                              const SizedBox(width: 8),
                              Expanded(child: Text('Çevresindeki ${request.radiusKm.toInt()} km alan içinde', style: const TextStyle(color: AppColors.textPrimary, fontSize: 14))),
                            ],
                          ),
                          if (request.maxBudget != null && request.maxBudget! > 0) ...[
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                const Icon(Icons.account_balance_wallet, color: AppColors.primary, size: 20),
                                const SizedBox(width: 8),
                                Expanded(child: Text('Bütçe Üst Limiti: ₺${request.maxBudget!.toInt()}', style: const TextStyle(color: AppColors.primaryDark, fontSize: 14, fontWeight: FontWeight.bold))),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 100),
                  ],
                ),
              ),
              Positioned(bottom: 0, left: 0, right: 0, child: _BottomActionBar(request: request)),
            ],
          );
        },
      ),
    );
  }
}

class _BottomActionBar extends ConsumerStatefulWidget {
  final ItemRequestEntity request;
  const _BottomActionBar({required this.request});

  @override
  ConsumerState<_BottomActionBar> createState() => _BottomActionBarState();
}

class _BottomActionBarState extends ConsumerState<_BottomActionBar> {
  bool _loading = false;

  void _showMsg(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  void _respondToRequest() async {
    final user = ref.read(authStateProvider).value;
    if (user == null) {
      _showMsg('Oturum açmanız gerekiyor.');
      return;
    }

    final selectedListingId = await showModalBottomSheet<String>(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => _SelectListingSheet(sellerId: user.uid),
    );

    if (selectedListingId == null) return;

    setState(() => _loading = true);
    try {
      final repo = ref.read(itemRequestRepositoryProvider);
      await repo.respondToRequest(widget.request.id, user.uid, selectedListingId);
      ref.invalidate(requestByIdProvider(widget.request.id));
      _showMsg('Talebe yanıt verdiniz! İlanınız alıcıya bildirildi.');
    } catch (e) {
      _showMsg('Hata: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider).value;
    final isOwner = user?.uid == widget.request.requesterId;

    return Container(
      padding: EdgeInsets.fromLTRB(20, 12, 20, MediaQuery.of(context).padding.bottom + 12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 12, offset: const Offset(0, -4))],
      ),
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : isOwner
              ? ElevatedButton(
                  onPressed: () {},
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.error, minimumSize: const Size(double.infinity, 48)),
                  child: const Text('Talebi Kaldır', style: TextStyle(color: Colors.white)),
                )
              : ElevatedButton.icon(
                  onPressed: _respondToRequest,
                  icon: const Icon(Icons.local_offer, color: Colors.white),
                  label: const Text('Kendi İlanımı Öner', style: TextStyle(color: Colors.white, fontSize: 16)),
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF4A90D9), minimumSize: const Size(double.infinity, 48)),
                ),
    );
  }
}

class _SelectListingSheet extends ConsumerWidget {
  final String sellerId;
  const _SelectListingSheet({required this.sellerId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final listingsAsync = ref.watch(userListingsProvider(sellerId));

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 24),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              'Hangi ilanınızı önermek istersiniz?',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 16),
          Flexible(
            child: listingsAsync.when(
              data: (listings) {
                if (listings.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('Önerecek aktif ilanınız bulunmuyor.'),
                  );
                }
                return ListView.separated(
                  shrinkWrap: true,
                  itemCount: listings.length,
                  separatorBuilder: (context, index) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final listing = listings[index];
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: listing.imageUrls.isNotEmpty
                            ? Image.network(listing.imageUrls.first, width: 50, height: 50, fit: BoxFit.cover)
                            : Container(width: 50, height: 50, color: Colors.grey[300], child: const Icon(Icons.image, color: Colors.white)),
                      ),
                      title: Text(listing.title, style: const TextStyle(fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
                      subtitle: Text('₺${listing.price.toInt()}', style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
                      onTap: () => Navigator.pop(context, listing.id),
                    );
                  },
                );
              },
              loading: () => const Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()),
              error: (err, _) => Padding(padding: const EdgeInsets.all(24), child: Text('Hata: $err')),
            ),
          ),
        ],
      ),
    );
  }
}
