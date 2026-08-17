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
  Timer? _timer;

  @override
  FutureOr<RiderLocation?> build(String arg) async {
    // Start polling when built
    _timer = Timer.periodic(const Duration(seconds: 10), (_) {
      _pollLocation();
    });

    ref.onDispose(() {
      _timer?.cancel();
    });

    return _fetchTracking();
  }

  Future<void> _pollLocation() async {
    try {
      final location = await _fetchTracking();
      state = AsyncValue.data(location);
    } catch (e) {
      // Don't override state with error on silent polling failure
    }
  }

  Future<RiderLocation?> _fetchTracking() async {
    final api = ref.read(deliveryApiProvider);
    final data = await api.getDeliveryTracking(arg);
    if (data == null) return null;
    return RiderLocation.fromJson(data);
  }
}
