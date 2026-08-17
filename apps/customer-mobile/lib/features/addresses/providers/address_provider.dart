import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/api_providers.dart';
import '../domain/address_model.dart';

final addressProvider = AsyncNotifierProvider<AddressNotifier, List<Address>>(
  () {
    return AddressNotifier();
  },
);

class AddressNotifier extends AsyncNotifier<List<Address>> {
  @override
  Future<List<Address>> build() async {
    return _fetchAddresses();
  }

  Future<List<Address>> _fetchAddresses() async {
    try {
      final addressApi = ref.read(addressApiProvider);
      final addressesData = await addressApi.getAddresses();
      return addressesData
          .map((e) => Address.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      rethrow;
    }
  }

  Future<void> addAddress({
    String? label,
    required String addressLine,
    String? area,
    required String city,
    required String stateField,
    required double latitude,
    required double longitude,
    String? instructions,
  }) async {
    final previousState = state.value ?? [];
    state = const AsyncValue.loading();
    try {
      final addressApi = ref.read(addressApiProvider);
      final newAddressData = await addressApi.createAddress(
        label: label,
        addressLine: addressLine,
        area: area,
        city: city,
        state: stateField,
        latitude: latitude,
        longitude: longitude,
        instructions: instructions,
      );
      final newAddress = Address.fromJson(newAddressData);
      state = AsyncValue.data([newAddress, ...previousState]);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> deleteAddress(String id) async {
    final previousState = state.value ?? [];
    state = const AsyncValue.loading();
    try {
      final addressApi = ref.read(addressApiProvider);
      await addressApi.deleteAddress(id);

      final updatedList = previousState.where((a) => a.id != id).toList();
      state = AsyncValue.data(updatedList);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}
