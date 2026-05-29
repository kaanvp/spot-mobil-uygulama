import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../data/models/notification_model.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../auth/domain/entities/user_entity.dart';

class NotificationsNotifier extends StateNotifier<AsyncValue<List<NotificationModel>>> {
  final FirebaseFirestore _firestore;
  final String _userId;
  StreamSubscription? _subscription;

  NotificationsNotifier(this._firestore, this._userId) : super(const AsyncValue.loading()) {
    _init();
  }

  void _init() {
    _subscription = _firestore
        .collection('notifications')
        .where('userId', isEqualTo: _userId)
        .snapshots()
        .listen((snapshot) {
      if (mounted) {
        var notifications = snapshot.docs.map((doc) => NotificationModel.fromFirestore(doc)).toList();
        notifications.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        if (notifications.length > 50) {
          notifications = notifications.take(50).toList();
        }
        state = AsyncValue.data(notifications);
      }
    }, onError: (e, st) {
      if (mounted) {
        state = AsyncValue.error(e, st);
      }
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  Future<void> markAsRead(String notificationId) async {
    try {
      await _firestore.collection('notifications').doc(notificationId).update({'isRead': true});
    } catch (e) {
      // ignore
    }
  }

  Future<void> markAllAsRead() async {
    final currentData = state.value;
    if (currentData == null) return;
    
    final unreadList = currentData.where((n) => !n.isRead).toList();
    if (unreadList.isEmpty) return;

    try {
      final batch = _firestore.batch();
      for (final n in unreadList) {
        batch.update(_firestore.collection('notifications').doc(n.id), {'isRead': true});
      }
      await batch.commit();
    } catch (e) {
      // ignore
    }
  }
}

final notificationsProvider = StateNotifierProvider<NotificationsNotifier, AsyncValue<List<NotificationModel>>>((ref) {
  final user = ref.watch(authStateProvider).value;
  final uid = user?.uid ?? '';

  // Kullanıcı değiştiğinde mevcut notifier'ı temizleyip yeniden oluştur
  ref.listen(authStateProvider, (AsyncValue<UserEntity?>? prev, AsyncValue<UserEntity?> next) {
    final prevUid = prev?.value?.uid;
    final nextUid = next.value?.uid;
    if (prevUid != nextUid) {
      ref.invalidateSelf();
    }
  });

  return NotificationsNotifier(FirebaseFirestore.instance, uid);
});

final unreadNotificationsCountProvider = Provider<int>((ref) {
  final notificationsState = ref.watch(notificationsProvider);
  return notificationsState.maybeWhen(
    data: (notifications) => notifications.where((n) => !n.isRead).length,
    orElse: () => 0,
  );
});
