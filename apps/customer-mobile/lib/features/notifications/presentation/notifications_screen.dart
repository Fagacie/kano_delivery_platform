import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:timeago/timeago.dart' as timeago;

import '../providers/notification_provider.dart';
import '../domain/notification_model.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notificationsAsync = ref.watch(notificationListProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          IconButton(
            icon: const Icon(Icons.done_all),
            tooltip: 'Mark all as read',
            onPressed: () {
              ref.read(notificationListProvider.notifier).markAllAsRead();
            },
          ),
        ],
      ),
      body: notificationsAsync.when(
        data: (notifications) {
          if (notifications.isEmpty) {
            return _buildEmptyState();
          }

          return RefreshIndicator(
            onRefresh: () =>
                ref.read(notificationListProvider.notifier).refresh(),
            child: ListView.separated(
              itemCount: notifications.length,
              separatorBuilder: (context, index) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final notification = notifications[index];
                return _NotificationTile(notification: notification);
              },
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('Failed to load notifications: $error'),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () =>
                    ref.read(notificationListProvider.notifier).refresh(),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.notifications_none, size: 64, color: Colors.grey.shade400),
          const SizedBox(height: 16),
          Text(
            'No notifications yet',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w500,
              color: Colors.grey.shade600,
            ),
          ),
        ],
      ),
    );
  }
}

class _NotificationTile extends ConsumerWidget {
  final NotificationModel notification;

  const _NotificationTile({required this.notification});

  IconData _getIconForType(String type) {
    switch (type) {
      case 'DELIVERY_CREATED':
      case 'DELIVERY_QUOTED':
        return Icons.add_box_outlined;
      case 'RIDER_ASSIGNED':
      case 'RIDER_ARRIVING':
        return Icons.directions_bike;
      case 'PACKAGE_PICKED_UP':
        return Icons.inventory_2_outlined;
      case 'DELIVERY_COMPLETED':
        return Icons.check_circle_outline;
      case 'DELIVERY_CANCELLED':
        return Icons.cancel_outlined;
      case 'PAYMENT_SUCCESSFUL':
        return Icons.payment;
      default:
        return Icons.notifications_active_outlined;
    }
  }

  Color _getColorForType(String type, bool isRead) {
    if (isRead) return Colors.grey;
    switch (type) {
      case 'DELIVERY_CREATED':
      case 'DELIVERY_QUOTED':
        return Colors.blue;
      case 'RIDER_ASSIGNED':
      case 'RIDER_ARRIVING':
      case 'PACKAGE_PICKED_UP':
        return Colors.orange;
      case 'DELIVERY_COMPLETED':
      case 'PAYMENT_SUCCESSFUL':
        return Colors.green;
      case 'DELIVERY_CANCELLED':
      case 'PAYMENT_FAILED':
        return Colors.red;
      default:
        return Colors.blue;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      tileColor: notification.isRead
          ? Colors.transparent
          : Colors.blue.withOpacity(0.05),
      leading: CircleAvatar(
        backgroundColor: _getColorForType(
          notification.type,
          notification.isRead,
        ).withOpacity(0.1),
        child: Icon(
          _getIconForType(notification.type),
          color: _getColorForType(notification.type, notification.isRead),
        ),
      ),
      title: Text(
        notification.title,
        style: TextStyle(
          fontWeight: notification.isRead ? FontWeight.normal : FontWeight.bold,
        ),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 4),
          Text(notification.body),
          const SizedBox(height: 4),
          Text(
            timeago.format(notification.createdAt),
            style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
          ),
        ],
      ),
      onTap: () {
        if (!notification.isRead) {
          ref
              .read(notificationListProvider.notifier)
              .markAsRead(notification.id);
        }
        if (notification.deliveryId != null) {
          context.push('/deliveries/${notification.deliveryId}');
        }
      },
    );
  }
}
