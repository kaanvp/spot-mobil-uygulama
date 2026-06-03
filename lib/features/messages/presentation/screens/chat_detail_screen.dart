// lib/features/messages/presentation/screens/chat_detail_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/user_avatar.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../providers/messages_provider.dart';
import '../../domain/entities/message_entity.dart';
import '../../domain/entities/chat_room_entity.dart';
import '../../../sales/presentation/providers/sales_provider.dart';
import '../../../sales/data/models/sale_transaction_model.dart';
import '../../../listings/presentation/providers/listings_provider.dart';
import 'package:timeago/timeago.dart' as timeago;

class ChatDetailScreen extends ConsumerStatefulWidget {
  final String roomId;
  const ChatDetailScreen({super.key, required this.roomId});

  @override
  ConsumerState<ChatDetailScreen> createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends ConsumerState<ChatDetailScreen> {
  final TextEditingController _msgController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _msgController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  /// Oda verisinden diğer kullanıcı ID'sini güvenle döner.
  /// Oda entity'si yoksa (yükleniyor vs.) boş döner.
  String _getOtherUserId(String roomId, String currentUserId,
      {ChatRoomEntity? room}) {
    // Oda entity'si varsa direkt kullan (en güvenli yol)
    if (room != null) return room.otherUserId(currentUserId);
    // Fallback: eski format uid1_uid2 için
    final parts = roomId.split('_');
    if (parts.length < 2) return '';
    return parts.firstWhere(
      (id) => id != currentUserId && id.isNotEmpty,
      orElse: () => parts[0],
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider).value;
    if (user == null) {
      return const Scaffold(
          body: Center(child: Text('Oturum açılmadı.')));
    }

    // StreamProvider — gerçek zamanlı oda bilgisi
    final roomsAsync = ref.watch(userChatRoomsProvider(user.uid));
    final room = roomsAsync.whenOrNull(
      data: (rooms) =>
          rooms.where((r) => r.roomId == widget.roomId).firstOrNull,
    );

    final otherUserId = _getOtherUserId(widget.roomId, user.uid, room: room);

    // Per-user clearedAt: bu tarihten önceki mesajlar gösterilmez
    final clearedAfterMs =
        room?.clearedAtFor(user.uid)?.millisecondsSinceEpoch;

    final messagesAsync = ref.watch(watchMessagesProvider(
      (roomId: widget.roomId, clearedAfterMs: clearedAfterMs, userId: user.uid),
    ));

    // Mesajlar geldiğinde okundu işaretle
    if (messagesAsync.hasValue) {
      ref
          .read(realtimeDbDataSourceProvider)
          .markMessagesAsRead(widget.roomId, user.uid);
    }

    final roomName = room?.otherUserName(user.uid) ?? 'Sohbet';
    final listingTitle = room?.listingTitle;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: AppColors.headerBg,
        elevation: 0,
        titleSpacing: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => context.pop(),
        ),
        title: Consumer(
          builder: (context, ref, child) {
            final otherUserAsync =
                ref.watch(userStreamProvider(otherUserId));
            return Row(
              children: [
                otherUserAsync.when(
                  data: (otherUser) => UserAvatar(
                    photoUrl: otherUser?.photoUrl,
                    radius: 18,
                    backgroundColor: Colors.white12,
                    placeholderIcon: Icons.person,
                  ),
                  loading: () => const CircleAvatar(
                    radius: 18,
                    backgroundColor: Colors.white12,
                    child: SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    ),
                  ),
                  error: (_, _) =>
                      const UserAvatar(radius: 18, backgroundColor: Colors.white12),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        otherUserAsync.value?.name ?? roomName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'PlusJakartaSans',
                        ),
                      ),
                      if (listingTitle != null)
                        Text(
                          listingTitle,
                          style: const TextStyle(
                              color: AppColors.textSecOnDark, fontSize: 11),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
        actions: [
          if (room?.listingId != null)
            IconButton(
              icon: const Icon(Icons.handshake_outlined, color: Colors.white),
              tooltip: 'Satış İşlemleri',
              onPressed: () {
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  shape: const RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.vertical(top: Radius.circular(24))),
                  builder: (_) => _TransactionBottomSheet(
                    listingId: room!.listingId!,
                    currentUserId: user.uid,
                    otherUserId: otherUserId,
                  ),
                );
              },
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: messagesAsync.when(
              data: (messages) {
                WidgetsBinding.instance
                    .addPostFrameCallback((_) => _scrollToBottom());
                if (messages.isEmpty) {
                  return const Center(
                      child: Text(
                          'Henüz mesaj yok. İlk mesajı siz gönderin!'));
                }
                return ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(16),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final msg = messages[index];
                    final isSystem = msg.senderId == 'system';
                    final isMe = msg.senderId == user.uid;

                    if (isSystem) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.amber.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              msg.text,
                              style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.orange,
                                  fontWeight: FontWeight.w600),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      );
                    }

                    return Align(
                      alignment: isMe
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        constraints: BoxConstraints(
                            maxWidth:
                                MediaQuery.of(context).size.width * 0.75),
                        decoration: BoxDecoration(
                          color: isMe
                              ? AppColors.primary
                              : const Color(0xFFF3F4F6),
                          borderRadius: BorderRadius.only(
                            topLeft: const Radius.circular(16),
                            topRight: const Radius.circular(16),
                            bottomLeft: Radius.circular(isMe ? 16 : 0),
                            bottomRight: Radius.circular(isMe ? 0 : 16),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              msg.text,
                              style: TextStyle(
                                  color: isMe
                                      ? Colors.white
                                      : const Color(0xFF1F2937),
                                  fontSize: 15),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              timeago.format(msg.sentAt, locale: 'tr'),
                              style: TextStyle(
                                  color: isMe
                                      ? Colors.white.withValues(alpha: 0.7)
                                      : Colors.black45,
                                  fontSize: 10),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (err, stack) =>
                  Center(child: Text('Hata: $err')),
            ),
          ),
          _buildMessageInput(user.uid),
        ],
      ),
    );
  }

  Widget _buildMessageInput(String senderId) {
    return Container(
      color: Colors.white,
      padding: EdgeInsets.fromLTRB(
          16, 12, 16, MediaQuery.of(context).padding.bottom + 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFFF3F4F6),
                borderRadius: BorderRadius.circular(24),
              ),
              child: TextField(
                controller: _msgController,
                maxLines: 5,
                minLines: 1,
                style: const TextStyle(fontSize: 15),
                decoration: const InputDecoration(
                  hintText: 'Mesajınızı yazın...',
                  border: InputBorder.none,
                  contentPadding:
                      EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  hintStyle:
                      TextStyle(color: Color(0xFF9CA3AF), fontSize: 14),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            onPressed: () => _sendMessage(senderId),
            icon: Container(
              padding: const EdgeInsets.all(8),
              decoration: const BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.send, color: Colors.white, size: 20),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _sendMessage(String senderId) async {
    final text = _msgController.text.trim();
    if (text.isEmpty) return;
    _msgController.clear();
    try {
      final msg = MessageEntity(
          id: '', senderId: senderId, text: text, sentAt: DateTime.now());
      await ref
          .read(realtimeDbDataSourceProvider)
          .sendMessage(widget.roomId, msg);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Hata: $e')));
      }
    }
  }
}

class _TransactionBottomSheet extends ConsumerWidget {
  final String listingId;
  final String currentUserId;
  final String otherUserId;

  const _TransactionBottomSheet({
    required this.listingId,
    required this.currentUserId,
    required this.otherUserId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final listingAsync = ref.watch(listingByIdProvider(listingId));
    final transactionAsync = ref.watch(watchTransactionProvider((
      listingId: listingId,
      currentUserId: currentUserId,
      otherUserId: otherUserId,
    )));

    return Container(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 24,
        bottom: MediaQuery.of(context).padding.bottom + 20,
      ),
      child: listingAsync.when(
        data: (listing) {
          if (listing == null) return const Text('İlan bulunamadı.');
          final sellerId = listing.sellerId;
          final buyerId =
              sellerId == currentUserId ? otherUserId : currentUserId;

          return transactionAsync.when(
            data: (transaction) {
              return _buildContent(
                  context, ref, transaction, sellerId, buyerId);
            },
            loading: () =>
                const Center(child: CircularProgressIndicator()),
            error: (err, _) => Text('Hata: $err'),
          );
        },
        loading: () => const SizedBox(
            height: 100,
            child: Center(child: CircularProgressIndicator())),
        error: (err, _) => Text('Hata: $err'),
      ),
    );
  }

  Widget _buildContent(BuildContext context, WidgetRef ref,
      SaleTransactionModel? transaction, String sellerId, String buyerId) {
    if (transaction == null || transaction.status == 'cancelled') {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.handshake_outlined,
              size: 64, color: AppColors.primary),
          const SizedBox(height: 16),
          const Text('Satışı Tamamla',
              style:
                  TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          const Text(
            'Eğer ürünü elden teslim aldıysanız/verdiyseniz "Satışı Tamamla" butonuna basarak süreci başlatabilirsiniz. Karşı tarafın onayı beklenecektir.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(vertical: 16)),
              onPressed: () async {
                try {
                  await ref
                      .read(salesRemoteDataSourceProvider)
                      .initiateSale(
                        listingId: listingId,
                        sellerId: sellerId,
                        buyerId: buyerId,
                        initiatorId: currentUserId,
                      );
                  if (context.mounted) Navigator.pop(context);
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(e.toString())));
                  }
                }
              },
              child: const Text('Satışı Tamamla (Onaya Gönder)',
                  style: TextStyle(
                      fontSize: 16,
                      color: Colors.white,
                      fontWeight: FontWeight.w600)),
            ),
          )
        ],
      );
    }

    if (transaction.status == 'pending') {
      final isInitiator = transaction.initiatorId == currentUserId;
      if (isInitiator) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.access_time, size: 64, color: Colors.orange),
            const SizedBox(height: 16),
            const Text('Onay Bekleniyor',
                style:
                    TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            const Text(
                'Satış işlemini başlattınız. Karşı tarafın 72 saat içinde onaylaması bekleniyor.',
                textAlign: TextAlign.center),
            const SizedBox(height: 24),
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Kapat')),
          ],
        );
      } else {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.help_outline, size: 64, color: Colors.orange),
            const SizedBox(height: 16),
            const Text('Satış Onayı',
                style:
                    TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            const Text(
                'Karşı taraf satışın gerçekleştiğini bildirdi. Onaylıyor musunuz?',
                textAlign: TextAlign.center),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () async {
                      try {
                        await ref
                            .read(salesRemoteDataSourceProvider)
                            .rejectSale(transaction.id, currentUserId);
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(e.toString())));
                        }
                      }
                    },
                    child: const Text('Reddet',
                        style: TextStyle(color: Colors.red)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green),
                    onPressed: () async {
                      try {
                        await ref
                            .read(salesRemoteDataSourceProvider)
                            .confirmSale(transaction.id, currentUserId);
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(e.toString())));
                        }
                      }
                    },
                    child: const Text('Onayla',
                        style: TextStyle(color: Colors.white)),
                  ),
                ),
              ],
            )
          ],
        );
      }
    }

    if (transaction.status == 'expired') {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.timer_off, size: 64, color: Colors.red),
          const SizedBox(height: 16),
          const Text('Süre Doldu',
              style:
                  TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          const Text('Bu işlemin 72 saatlik onay süresi dolmuş.',
              textAlign: TextAlign.center),
          const SizedBox(height: 24),
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Kapat')),
        ],
      );
    }

    if (transaction.status == 'confirmed') {
      final isSeller = transaction.sellerId == currentUserId;
      final hasRated =
          isSeller ? transaction.sellerRated : transaction.buyerRated;

      if (hasRated) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check_circle, size: 64, color: Colors.green),
            const SizedBox(height: 16),
            const Text('Satış Tamamlandı',
                style:
                    TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            const Text(
                'Bu alışveriş başarıyla tamamlandı ve değerlendirmeniz kaydedildi.',
                textAlign: TextAlign.center),
            const SizedBox(height: 24),
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Kapat')),
          ],
        );
      } else {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.star_outline, size: 64, color: Colors.amber),
            const SizedBox(height: 16),
            const Text('Değerlendir',
                style:
                    TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            const Text(
                'Satış başarıyla onaylandı. Şimdi karşı tarafı değerlendirebilirsiniz.',
                textAlign: TextAlign.center),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    padding:
                        const EdgeInsets.symmetric(vertical: 16)),
                onPressed: () {
                  _showRatingDialog(
                      context, ref, transaction.id, currentUserId);
                },
                child: const Text('Puan Ver',
                    style: TextStyle(
                        fontSize: 16,
                        color: Colors.white,
                        fontWeight: FontWeight.w600)),
              ),
            )
          ],
        );
      }
    }

    return const SizedBox();
  }

  void _showRatingDialog(BuildContext context, WidgetRef ref,
      String transactionId, String currentUserId) {
    double rating = 5.0;
    String comment = '';
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Değerlendirme'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Bu alışveriş için 1 ile 5 arası bir puan verin:'),
            const SizedBox(height: 16),
            StatefulBuilder(builder: (c, setState) {
              return Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (index) {
                  return IconButton(
                    icon: Icon(
                        index < rating ? Icons.star : Icons.star_border,
                        color: Colors.amber,
                        size: 32),
                    onPressed: () =>
                        setState(() => rating = index + 1.0),
                  );
                }),
              );
            }),
            TextField(
              decoration:
                  const InputDecoration(hintText: 'Yorumunuz (opsiyonel)'),
              onChanged: (val) => comment = val,
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('İptal')),
          ElevatedButton(
            onPressed: () async {
              try {
                await ref
                    .read(salesRemoteDataSourceProvider)
                    .rateTransaction(
                      transactionId: transactionId,
                      reviewerId: currentUserId,
                      rating: rating,
                      comment: comment,
                    );
                if (ctx.mounted) Navigator.pop(ctx);
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(e.toString())));
                }
              }
            },
            child: const Text('Gönder'),
          ),
        ],
      ),
    );
  }
}
