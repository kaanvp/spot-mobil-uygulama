// lib/features/messages/presentation/screens/messages_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shimmer/shimmer.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/user_avatar.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../providers/messages_provider.dart';
import 'package:timeago/timeago.dart' as timeago;

class MessagesScreen extends ConsumerWidget {
  const MessagesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).value;

    return Scaffold(
      backgroundColor: AppColors.headerBg,
      body: Column(
        children: [
          const _MessagesHeader(),
          Expanded(
            child: Container(
              decoration: const BoxDecoration(
                color: AppColors.pageBg,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
                child: user != null
                    ? _ChatRoomList(
                        uid: user.uid,
                        onRoomTap: (roomId) {
                          context.push('/chat/$roomId');
                        },
                      )
                    : const Center(child: Text('Oturum açmanız gerekiyor.')),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MessagesHeader extends StatelessWidget {
  const _MessagesHeader();

  @override
  Widget build(BuildContext context) {
    final canPop = GoRouter.of(context).canPop();

    return Container(
      color: AppColors.headerBg,
      padding: const EdgeInsets.fromLTRB(20, 52, 20, 24),
      child: Row(
        children: [
          if (canPop)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: GestureDetector(
                onTap: () => context.pop(),
                child: const Icon(Icons.arrow_back, color: Colors.white),
              ),
            ),
          const Text(
            'Mesajlar',
            style: TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.w700,
              fontFamily: 'PlusJakartaSans',
            ),
          ),
        ],
      ),
    );
  }
}

class _ChatRoomList extends ConsumerWidget {
  final String uid;
  final ValueChanged<String> onRoomTap;

  const _ChatRoomList({required this.uid, required this.onRoomTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // StreamProvider — gerçek zamanlı güncelleme
    final roomsAsync = ref.watch(userChatRoomsProvider(uid));

    return roomsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('Hata: $err')),
      data: (rooms) {
        if (rooms.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.chat_bubble_outline,
                    size: 64, color: AppColors.textHint),
                SizedBox(height: 16),
                Text(
                  'Henüz mesajınız yok.',
                  style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 16,
                      fontWeight: FontWeight.w600),
                ),
                SizedBox(height: 8),
                Text(
                  'Satıcılarla veya alıcılarla \nyaptığınız görüşmeler burada görünür.',
                  textAlign: TextAlign.center,
                  style:
                      TextStyle(color: AppColors.textHint, fontSize: 14),
                ),
              ],
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: rooms.length,
          separatorBuilder: (_, _) =>
              const Divider(height: 1, indent: 72),
          itemBuilder: (context, i) {
            final room = rooms[i];
            return Dismissible(
              key: Key(room.roomId),
              direction: DismissDirection.endToStart,
              background: Container(
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                color: Colors.red,
                child: const Icon(Icons.delete, color: Colors.white),
              ),
              confirmDismiss: (_) async {
                // Kullanıcıya onay sor
                return await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Sohbeti Sil'),
                    content: const Text(
                        'Bu sohbeti silmek istediğinize emin misiniz? Yalnızca sizin için silinir.'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('Vazgeç'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        style: TextButton.styleFrom(
                            foregroundColor: Colors.red),
                        child: const Text('Sil'),
                      ),
                    ],
                  ),
                );
              },
              onDismissed: (_) async {
                try {
                  // Soft delete: sadece bu kullanıcı için gizle
                  await ref
                      .read(realtimeDbDataSourceProvider)
                      .softDeleteChatRoom(room.roomId, uid);
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Sohbet silinemedi: $e')),
                    );
                  }
                }
              },
              child: ListTile(
                onTap: () => onRoomTap(room.roomId),
                leading: Consumer(
                  builder: (context, ref, child) {
                    final otherUserAsync =
                        ref.watch(userStreamProvider(room.otherUserId(uid)));
                    return otherUserAsync.when(
                      data: (otherUser) => UserAvatar(
                        photoUrl: otherUser?.photoUrl,
                        radius: 24,
                      ),
                      loading: () => const _ShimmerAvatar(radius: 24),
                      error: (err, stack) => const UserAvatar(radius: 24),
                    );
                  },
                ),
                title: Text(
                  room.otherUserName(uid),
                  style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1A1A2E)),
                ),
                subtitle: Builder(
                  builder: (context) {
                    // clearedAt sonrası: eski lastMessage'ı gösterme
                    final cleared = room.clearedAtFor(uid);
                    final msgTime = room.lastMessageAt;
                    final isStale = cleared != null &&
                        msgTime != null &&
                        msgTime.isBefore(cleared);

                    final displayMessage = isStale
                        ? '...'
                        : room.lastMessage ?? '...';

                    final subtitle = room.listingTitle != null
                        ? '${room.listingTitle} · $displayMessage'
                        : displayMessage;

                    return Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                        fontWeight: (!isStale &&
                                room.lastMessageSenderId != null &&
                                room.lastMessageSenderId != uid)
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    );
                  },
                ),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (room.lastMessageAt != null)
                      Text(
                        timeago.format(room.lastMessageAt!, locale: 'tr'),
                        style: const TextStyle(
                            color: AppColors.textHint, fontSize: 12),
                      ),
                    if (room.lastMessageSenderId != null &&
                        room.lastMessageSenderId != uid)
                      Container(
                        margin: const EdgeInsets.only(top: 4),
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _ShimmerAvatar extends StatelessWidget {
  final double radius;
  const _ShimmerAvatar({required this.radius});

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: Container(
        width: radius * 2,
        height: radius * 2,
        decoration: const BoxDecoration(
            color: Colors.white, shape: BoxShape.circle),
      ),
    );
  }
}
