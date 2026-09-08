import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/api_providers.dart';

class ActiveDeliveryNotifier extends AutoDisposeAsyncNotifier<Map<String, dynamic>?> {
  StreamSubscription? _sub;
  String? _currentDeliveryId;

  @override
  FutureOr<Map<String, dynamic>?> build() async {
    final delivery = await _fetchActiveDelivery();
    if (delivery != null) {
      _setupRealtime(delivery['id']);
    }

    ref.onDispose(() {
      _cleanupRealtime();
    });

    return delivery;
  }

  Future<Map<String, dynamic>?> _fetchActiveDelivery() async {
    final riderApi = ref.read(riderApiProvider);
    return riderApi.getActiveDelivery();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    try {
      final delivery = await _fetchActiveDelivery();
      if (delivery != null) {
        _setupRealtime(delivery['id']);
      } else {
        _cleanupRealtime();
      }
      state = AsyncValue.data(delivery);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  void _setupRealtime(String deliveryId) {
    if (_currentDeliveryId == deliveryId) return;
    
    final realtime = ref.read(apiClientProvider).realtime;
    if (_currentDeliveryId != null) {
      realtime.leaveDelivery(_currentDeliveryId!);
    }
    
    _currentDeliveryId = deliveryId;
    realtime.joinDelivery(deliveryId);
    
    _sub?.cancel();
    _sub = realtime.deliveryEventStream.listen((event) {
      final payload = event['payload'];
      if (payload != null && payload['deliveryId'] == deliveryId) {
        if (event['type'] == 'DELIVERY_CANCELLED') {
          // Delivery was cancelled by customer/system, refresh to clear it
          refresh();
        }
      }
    });
  }

  void _cleanupRealtime() {
    _sub?.cancel();
    _sub = null;
    if (_currentDeliveryId != null) {
      ref.read(apiClientProvider).realtime.leaveDelivery(_currentDeliveryId!);
      _currentDeliveryId = null;
    }
  }

  Future<void> markArriving(String deliveryId) async {
    final riderApi = ref.read(riderApiProvider);
    await riderApi.markArriving(deliveryId);
    await refresh();
  }

  Future<void> confirmPickup(String deliveryId) async {
    final riderApi = ref.read(riderApiProvider);
    await riderApi.confirmPickup(deliveryId);
    await refresh();
  }

  Future<void> startDelivery(String deliveryId) async {
    final riderApi = ref.read(riderApiProvider);
    await riderApi.startDelivery(deliveryId);
    await refresh();
  }

  Future<void> completeDelivery(String deliveryId) async {
    final riderApi = ref.read(riderApiProvider);
    await riderApi.completeDelivery(deliveryId);
    await refresh();
  }
}

final activeDeliveryProvider = AutoDisposeAsyncNotifierProvider<ActiveDeliveryNotifier, Map<String, dynamic>?>(() {
  return ActiveDeliveryNotifier();
});
