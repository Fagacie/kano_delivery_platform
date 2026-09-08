import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/api_providers.dart';
import '../domain/tracking_model.dart';

final trackingProvider =
    AutoDisposeAsyncNotifierProviderFamily<
      TrackingNotifier,
      RiderLocation?,
      String
    >(() {
      return TrackingNotifier();
    });

class TrackingNotifier
    extends AutoDisposeFamilyAsyncNotifier<RiderLocation?, String> {

  @override
  FutureOr<RiderLocation?> build(String arg) async {
    final apiClient = ref.read(apiClientProvider);
    
    final sub = apiClient.realtime.deliveryEventStream.listen((event) {
      if (event['type'] == 'RIDER_LOCATION_UPDATED') {
        final payload = event['payload'];
        if (payload['deliveryId'] == arg) {
          state = AsyncValue.data(RiderLocation.fromJson(payload));
        }
      }
    });

    ref.onDispose(() {
      sub.cancel();
    });

    return _fetchTracking();
  }


  Future<RiderLocation?> _fetchTracking() async {
    final api = ref.read(deliveryApiProvider);
    final data = await api.getDeliveryTracking(arg);
    if (data == null) return null;
    return RiderLocation.fromJson(data);
  }
}
