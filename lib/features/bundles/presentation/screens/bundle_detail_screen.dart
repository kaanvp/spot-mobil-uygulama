// lib/features/bundles/presentation/screens/bundle_detail_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/network/whatsapp_launcher.dart';
import '../../domain/entities/bundle_entity.dart';
import '../providers/bundles_provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../messages/presentation/providers/messages_provider.dart';

class BundleDetailScreen extends ConsumerStatefulWidget {
  final String bundleId;
  const BundleDetailScreen({super.key, required this.bundleId});

  @override
  ConsumerState<BundleDetailScreen> createState() => _BundleDetailScreenState();
}

class _BundleDetailScreenState extends ConsumerState<BundleDetailScreen> {
  @override
  Widget build(BuildContext context) {
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);

    final bundleAsync = ref.watch(bundleByIdProvider(widget.bundleId));

    return Scaffold(
      backgroundColor: Colors.white,
      extendBodyBehindAppBar: true,
      body: bundleAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Hata: $err')),
        data: (bundle) {
          if (bundle == null) return const Center(child: Text('Paket bulunamadı!'));

          return Stack(
            children: [
              SingleChildScrollView(
                child: Column(
                  children: [
                    _PhotoSection(bundle: bundle, onBackTap: () => Navigator.pop(context)),
                    _ContentSection(bundle: bundle),
                    const SizedBox(height: 90),
                  ],
                ),
              ),
              Positioned(bottom: 0, left: 0, right: 0, child: _BottomActionBar(bundle: bundle)),
            ],
          );
        },
      ),
    );
  }
}

class _PhotoSection extends StatelessWidget {
  final BundleEntity bundle;
  final VoidCallback onBackTap;

  const _PhotoSection({required this.bundle, required this.onBackTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 350,
      child: Stack(
        children: [
          Positioned.fill(
            child: bundle.coverImageUrl.isEmpty
                ? Container(color: Colors.grey[300], child: const Icon(Icons.inventory_2, size: 50, color: Colors.white))
                : Image.network(bundle.coverImageUrl, fit: BoxFit.cover),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.black54, Colors.transparent, Colors.transparent],
                  stops: const [0.0, 0.3, 1.0],
                ),
              ),
            ),
          ),
          Positioned(
            top: 52, left: 16,
            child: GestureDetector(
              onTap: onBackTap,
              child: Container(width: 40, height: 40, decoration: const BoxDecoration(color: Colors.black45, shape: BoxShape.circle), child: const Icon(Icons.arrow_back, color: Colors.white, size: 22)),
            ),
          ),
          Positioned(
            bottom: 16, right: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(color: AppColors.warning, borderRadius: BorderRadius.circular(20)),
              child: Text('${bundle.activeItemCount} Ürün', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }
}

class _ContentSection extends StatelessWidget {
  final BundleEntity bundle;
  const _ContentSection({required this.bundle});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(bundle.title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, height: 1.3, color: AppColors.textPrimary)),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('₺${bundle.totalPrice.toInt()}', style: const TextStyle(color: AppColors.warning, fontSize: 26, fontWeight: FontWeight.bold)),
              if (bundle.discountPercent > 0) ...[
                const SizedBox(width: 8),
                Text('₺${bundle.originalPrice.toInt()}', style: const TextStyle(color: AppColors.textHint, fontSize: 16, decoration: TextDecoration.lineThrough)),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(color: AppColors.error.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(4)),
                  child: Text('%${bundle.discountPercent} İndirim', style: const TextStyle(color: AppColors.error, fontSize: 12, fontWeight: FontWeight.bold)),
                ),
              ],
            ],
          ),
          const SizedBox(height: 20),
          const Divider(),
          const SizedBox(height: 16),
          // Bundle items
          const Text('Paket İçeriği', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: bundle.items.length,
            itemBuilder: (context, index) {
              final item = bundle.items[index];
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: item.primaryImage.isNotEmpty
                          ? Image.network(item.primaryImage, width: 60, height: 60, fit: BoxFit.cover)
                          : Container(width: 60, height: 60, color: Colors.grey[300], child: const Icon(Icons.image, color: Colors.white)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                          Text(item.category, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                          if (item.isSold)
                            const Text('Satıldı', style: TextStyle(color: AppColors.error, fontWeight: FontWeight.bold, fontSize: 12))
                          else
                            Text('₺${item.price.toInt()}', style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 13)),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 16),
          Text(bundle.description, style: const TextStyle(color: AppColors.textSecondary, fontSize: 14, height: 1.6)),
        ],
      ),
    );
  }
}

class _BottomActionBar extends ConsumerStatefulWidget {
  final BundleEntity bundle;
  const _BottomActionBar({required this.bundle});

  @override
  ConsumerState<_BottomActionBar> createState() => _BottomActionBarState();
}

class _BottomActionBarState extends ConsumerState<_BottomActionBar> {
  bool _loading = false;

  void _showMsg(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _startInAppChat() async {
    final user = ref.read(authStateProvider).value;
    if (user == null) { _showMsg('Mesaj göndermek için oturum açmalısınız.'); return; }
    if (user.uid == widget.bundle.sellerId) { _showMsg('Kendi paketinize mesaj gönderemezsiniz.'); return; }
    setState(() => _loading = true);
    try {
      final dataSource = ref.read(realtimeDbDataSourceProvider);
      final roomId = await dataSource
          .createOrGetChatRoom(
            user.uid, widget.bundle.sellerId,
            listingId: widget.bundle.id, listingTitle: widget.bundle.title,
            buyerName: user.name, sellerName: widget.bundle.sellerName,
          )
          .timeout(const Duration(seconds: 10));
      if (mounted) context.push('/chat/$roomId');
    } catch (e) {
      if (mounted) _showMsg('Mesaj başlatılamadı: ${e.toString().replaceAll("Exception: ", "")}');
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider).value;
    final isOwner = user?.uid == widget.bundle.sellerId;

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
              child: const Text('Paketi Kaldır', style: TextStyle(color: Colors.white)),
            )
          : Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _startInAppChat,
                        icon: const Icon(Icons.chat_bubble_outline),
                        label: const Text('Mesaj'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () async {
                           final phone = widget.bundle.sellerPhone;
                           if (phone == null || phone.isEmpty) { _showMsg('Satıcı telefon numarası bulunamadı.'); return; }
                           try {
                             await WhatsAppLauncher.launch(phone: phone, text: 'Merhaba, "${widget.bundle.title}" paketi hakkında bilgi almak istiyorum.');
                           } catch (e) {
                             _showMsg('WhatsApp hatası');
                           }
                        },
                        icon: const Icon(Icons.send, color: Colors.white),
                        label: const Text('WhatsApp', style: TextStyle(color: Colors.white)),
                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
                      ),
                    ),
                  ],
                ),
    );
  }
}
