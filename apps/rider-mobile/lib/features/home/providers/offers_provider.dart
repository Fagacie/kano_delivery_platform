import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:api_client/api_client.dart';
import '../../../core/providers/api_client_provider.dart';

final offersProvider = StateNotifierProvider<OffersNotifier, AsyncValue<List<dynamic>>>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return OffersNotifier(apiClient);
});

class OffersNotifier extends StateNotifier<AsyncValue<List<dynamic>>> {
  final ApiClient apiClient;

  OffersNotifier(this.apiClient) : super(const AsyncValue.loading()) {
    fetchOffers();
  }

  Future<void> fetchOffers() async {
    try {
      state = const AsyncValue.loading();
      final offers = await apiClient.rider.getOffers();
      state = AsyncValue.data(offers);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> acceptOffer(String id) async {
    try {
      await apiClient.rider.acceptOffer(id);
      await fetchOffers();
    } catch (e) {
      rethrow;
    }
  }

  Future<void> rejectOffer(String id) async {
    try {
      await apiClient.rider.rejectOffer(id);
      await fetchOffers();
    } catch (e) {
      rethrow;
    }
  }
}
