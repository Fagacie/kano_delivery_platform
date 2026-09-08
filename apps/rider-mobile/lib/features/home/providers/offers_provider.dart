import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/api_providers.dart';

class OffersNotifier extends AsyncNotifier<List<dynamic>> {
  @override
  FutureOr<List<dynamic>> build() async {
    return _fetchOffers();
  }

  Future<List<dynamic>> _fetchOffers() async {
    final riderApi = ref.read(riderApiProvider);
    final offers = await riderApi.getOffers();
    return offers;
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    try {
      final offers = await _fetchOffers();
      state = AsyncValue.data(offers);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  Future<void> acceptOffer(String offerId) async {
    final riderApi = ref.read(riderApiProvider);
    await riderApi.acceptOffer(offerId);
    await refresh();
  }

  Future<void> rejectOffer(String offerId) async {
    final riderApi = ref.read(riderApiProvider);
    await riderApi.rejectOffer(offerId);
    
    final currentState = state.valueOrNull ?? [];
    state = AsyncValue.data(
      currentState.where((o) => o['id'] != offerId).toList()
    );
  }
}

final offersProvider = AsyncNotifierProvider<OffersNotifier, List<dynamic>>(() {
  return OffersNotifier();
});
