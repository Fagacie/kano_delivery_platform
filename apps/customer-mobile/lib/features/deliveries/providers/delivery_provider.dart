import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/api_providers.dart';
import '../domain/delivery_model.dart';

final deliveryListProvider =
    AsyncNotifierProvider<DeliveryListNotifier, List<Delivery>>(() {
      return DeliveryListNotifier();
    });

class DeliveryListNotifier extends AsyncNotifier<List<Delivery>> {
  @override
  Future<List<Delivery>> build() async {
    return _fetchDeliveries();
  }

  Future<List<Delivery>> _fetchDeliveries() async {
    final deliveryApi = ref.read(deliveryApiProvider);
    final data = await deliveryApi.getDeliveries();
    return data
        .map((e) => Delivery.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Delivery?> createDelivery({
    required String pickupAddressId,
    required String destinationAddressId,
    required String packageDescription,
    String? packageCategory,
    required String packageSize,
    double? packageWeightKg,
    double? packageValue,
    bool fragile = false,
    String priority = 'STANDARD',
  }) async {
    final deliveryApi = ref.read(deliveryApiProvider);
    final data = await deliveryApi.createDelivery(
      pickupAddressId: pickupAddressId,
      destinationAddressId: destinationAddressId,
      packageDescription: packageDescription,
      packageCategory: packageCategory,
      packageSize: packageSize,
      packageWeightKg: packageWeightKg,
      packageValue: packageValue,
      fragile: fragile,
      priority: priority,
    );
    final newDelivery = Delivery.fromJson(data);

    // Add to top of list
    final currentList = state.value ?? [];
    state = AsyncValue.data([newDelivery, ...currentList]);

    return newDelivery;
  }

  Future<void> cancelDelivery(String id) async {
    final deliveryApi = ref.read(deliveryApiProvider);
    final data = await deliveryApi.cancelDelivery(id);
    final cancelledDelivery = Delivery.fromJson(data);

    // Update in list
    final currentList = state.value ?? [];
    final updatedList = currentList.map((d) {
      if (d.id == id) {
        return cancelledDelivery;
      }
      return d;
    }).toList();
    state = AsyncValue.data(updatedList);
  }
}
