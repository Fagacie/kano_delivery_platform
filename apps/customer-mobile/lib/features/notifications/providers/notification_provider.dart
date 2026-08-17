import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/api_providers.dart';
import '../domain/notification_model.dart';

final unreadNotificationCountProvider =
    StateNotifierProvider<UnreadCountNotifier, int>((ref) {
      final notifier = UnreadCountNotifier(ref);
      notifier.refresh();
      return notifier;
    });

class UnreadCountNotifier extends StateNotifier<int> {
  final Ref _ref;

  UnreadCountNotifier(this._ref) : super(0);

  Future<void> refresh() async {
    try {
      final api = _ref.read(notificationApiProvider);
      final count = await api.getUnreadCount();
      state = count;
    } catch (e) {
      // Ignore errors for unread count
    }
  }

  void decrement() {
    if (state > 0) state--;
  }

  void clear() {
    state = 0;
  }
}

final notificationListProvider =
    AsyncNotifierProvider<NotificationListNotifier, List<NotificationModel>>(
      () {
        return NotificationListNotifier();
      },
    );

class NotificationListNotifier extends AsyncNotifier<List<NotificationModel>> {
  @override
  Future<List<NotificationModel>> build() async {
    final api = ref.read(notificationApiProvider);
    final rawData = await api.getNotifications();
    return rawData.map((e) => NotificationModel.fromJson(e)).toList();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final api = ref.read(notificationApiProvider);
      final rawData = await api.getNotifications();
      ref.read(unreadNotificationCountProvider.notifier).refresh();
      return rawData.map((e) => NotificationModel.fromJson(e)).toList();
    });
  }

  Future<void> markAsRead(String id) async {
    try {
      final api = ref.read(notificationApiProvider);
      await api.markAsRead(id);

      // Update local state
      if (state.hasValue) {
        final notifications = state.value!;
        final index = notifications.indexWhere((n) => n.id == id);
        if (index != -1 && !notifications[index].isRead) {
          final updated = List<NotificationModel>.from(notifications);
          final old = updated[index];
          updated[index] = NotificationModel(
            id: old.id,
            userId: old.userId,
            type: old.type,
            title: old.title,
            body: old.body,
            isRead: true,
            deliveryId: old.deliveryId,
            metadata: old.metadata,
            createdAt: old.createdAt,
          );
          state = AsyncValue.data(updated);
          ref.read(unreadNotificationCountProvider.notifier).decrement();
        }
      }
    } catch (e) {
      // Let it silently fail or log it
    }
  }

  Future<void> markAllAsRead() async {
    try {
      final api = ref.read(notificationApiProvider);
      await api.markAllAsRead();

      if (state.hasValue) {
        final notifications = state.value!;
        final updated = notifications.map((n) {
          if (n.isRead) return n;
          return NotificationModel(
            id: n.id,
            userId: n.userId,
            type: n.type,
            title: n.title,
            body: n.body,
            isRead: true,
            deliveryId: n.deliveryId,
            metadata: n.metadata,
            createdAt: n.createdAt,
          );
        }).toList();
        state = AsyncValue.data(updated);
        ref.read(unreadNotificationCountProvider.notifier).clear();
      }
    } catch (e) {
      // Let it silently fail
    }
  }
}
