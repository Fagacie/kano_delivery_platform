import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:api_client/api_client.dart';
import '../../../core/providers/api_providers.dart';

class RiderLocationState {
  final Position? currentPosition;
  final bool isTracking;
  final bool permissionGranted;
  final String? error;

  RiderLocationState({
    this.currentPosition,
    this.isTracking = false,
    this.permissionGranted = false,
    this.error,
  });

  RiderLocationState copyWith({
    Position? currentPosition,
    bool? isTracking,
    bool? permissionGranted,
    String? error,
  }) {
    return RiderLocationState(
      currentPosition: currentPosition ?? this.currentPosition,
      isTracking: isTracking ?? this.isTracking,
      permissionGranted: permissionGranted ?? this.permissionGranted,
      error: error,
    );
  }
}

class RiderLocationNotifier extends StateNotifier<RiderLocationState> {
  final RiderApi _riderApi;
  StreamSubscription<Position>? _positionSubscription;
  String? _activeDeliveryId;

  RiderLocationNotifier(this._riderApi) : super(RiderLocationState());

  @override
  void dispose() {
    stopTracking();
    super.dispose();
  }

  Future<bool> checkAndRequestPermissions() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      state = state.copyWith(error: 'Location services are disabled.');
      return false;
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        state = state.copyWith(error: 'Location permissions are denied');
        return false;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      state = state.copyWith(error: 'Location permissions are permanently denied, we cannot request permissions.');
      return false;
    }

    state = state.copyWith(permissionGranted: true, error: null);
    return true;
  }

  Future<void> startTracking(String deliveryId) async {
    final hasPermission = await checkAndRequestPermissions();
    if (!hasPermission) return;

    if (_isTracking() && _activeDeliveryId == deliveryId) {
      return; // Already tracking this delivery
    }

    stopTracking();
    _activeDeliveryId = deliveryId;
    
    // Get initial position immediately
    try {
      final initialPos = await Geolocator.getCurrentPosition();
      state = state.copyWith(currentPosition: initialPos, isTracking: true);
      _postLocation(initialPos);
    } catch (e) {
      state = state.copyWith(error: 'Failed to get initial location: $e');
    }

    const locationSettings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 10, // Update every 10 meters
    );

    _positionSubscription = Geolocator.getPositionStream(locationSettings: locationSettings).listen(
      (Position position) {
        state = state.copyWith(currentPosition: position);
        _postLocation(position);
      },
      onError: (e) {
        state = state.copyWith(error: 'Error tracking location: $e');
      }
    );
  }

  bool _isTracking() {
    return _positionSubscription != null;
  }

  void stopTracking() {
    _positionSubscription?.cancel();
    _positionSubscription = null;
    _activeDeliveryId = null;
    state = state.copyWith(isTracking: false);
  }

  Future<void> _postLocation(Position position) async {
    if (_activeDeliveryId == null) return;
    try {
      await _riderApi.updateLocation(
        deliveryId: _activeDeliveryId!,
        latitude: position.latitude,
        longitude: position.longitude,
        accuracyM: position.accuracy,
      );
    } catch (e) {
      // Failed to post location
    }
  }
}

final riderLocationProvider = StateNotifierProvider<RiderLocationNotifier, RiderLocationState>((ref) {
  final riderApi = ref.watch(riderApiProvider);
  return RiderLocationNotifier(riderApi);
});
