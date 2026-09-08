import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/api_providers.dart';

class ActiveDeliveryNotifier extends AutoDisposeAsyncNotifier<Map<String, dynamic>?> {
  @override
  FutureOr<Map<String, dynamic>?> build() async {
    return _fetchActiveDelivery();
  }

  Future<Map<String, dynamic>?> _fetchActiveDelivery() async {
    final riderApi = ref.read(riderApiProvider);
    return riderApi.getActiveDelivery();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    try {
      final delivery = await _fetchActiveDelivery();
      state = AsyncValue.data(delivery);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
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
