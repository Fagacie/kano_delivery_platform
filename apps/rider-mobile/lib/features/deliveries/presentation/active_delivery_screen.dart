import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../providers/active_delivery_provider.dart';
import '../providers/rider_location_provider.dart';

class ActiveDeliveryScreen extends ConsumerStatefulWidget {
  const ActiveDeliveryScreen({super.key});

  @override
  ConsumerState<ActiveDeliveryScreen> createState() => _ActiveDeliveryScreenState();
}

class _ActiveDeliveryScreenState extends ConsumerState<ActiveDeliveryScreen> {
  GoogleMapController? _mapController;

  @override
  void initState() {
    super.initState();
    // Re-fetch delivery on start
    ref.read(activeDeliveryProvider.future).then((delivery) {
      if (delivery != null) {
        ref.read(riderLocationProvider.notifier).startTracking(delivery['id']);
      }
    });
  }

  @override
  void deactivate() {
    // When leaving this screen, we can stop tracking.
    // However, if we want background tracking while navigating, we shouldn't stop here.
    // For M1.5.17, we keep it simple and track while screen is active.
    super.deactivate();
  }
  
  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }

  Future<void> _launchMaps(double lat, double lng) async {
    final uri = Uri.parse('google.navigation:q=$lat,$lng');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      // Fallback
      final fallbackUri = Uri.parse('https://www.google.com/maps/dir/?api=1&destination=$lat,$lng');
      if (await canLaunchUrl(fallbackUri)) {
        await launchUrl(fallbackUri, mode: LaunchMode.externalApplication);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final deliveryAsync = ref.watch(activeDeliveryProvider);
    final locationState = ref.watch(riderLocationProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Active Delivery'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              ref.invalidate(activeDeliveryProvider);
            },
          )
        ],
      ),
      body: deliveryAsync.when(
        data: (delivery) {
          if (delivery == null) {
            return const Center(child: Text('No active delivery found.'));
          }

          final pickupLat = delivery['pickupAddress']['latitude'] as double;
          final pickupLng = delivery['pickupAddress']['longitude'] as double;
          final destLat = delivery['destinationAddress']['latitude'] as double;
          final destLng = delivery['destinationAddress']['longitude'] as double;

          final markers = {
            Marker(
              markerId: const MarkerId('pickup'),
              position: LatLng(pickupLat, pickupLng),
              infoWindow: const InfoWindow(title: 'Pickup Location'),
              icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange),
            ),
            Marker(
              markerId: const MarkerId('destination'),
              position: LatLng(destLat, destLng),
              infoWindow: const InfoWindow(title: 'Destination'),
              icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
            ),
          };

          if (locationState.currentPosition != null) {
            markers.add(
              Marker(
                markerId: const MarkerId('rider'),
                position: LatLng(
                  locationState.currentPosition!.latitude,
                  locationState.currentPosition!.longitude,
                ),
                infoWindow: const InfoWindow(title: 'You'),
                icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
              ),
            );
          }

          return Column(
            children: [
              if (locationState.error != null)
                Container(
                  color: Colors.red.shade100,
                  padding: const EdgeInsets.all(8),
                  child: Row(
                    children: [
                      const Icon(Icons.error, color: Colors.red),
                      const SizedBox(width: 8),
                      Expanded(child: Text(locationState.error!)),
                    ],
                  ),
                ),
              Expanded(
                child: GoogleMap(
                  initialCameraPosition: CameraPosition(
                    target: LatLng(pickupLat, pickupLng),
                    zoom: 13,
                  ),
                  markers: markers,
                  myLocationEnabled: true,
                  myLocationButtonEnabled: true,
                  onMapCreated: (controller) {
                    _mapController = controller;
                  },
                ),
              ),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black12,
                      blurRadius: 10,
                      offset: const Offset(0, -2),
                    )
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Status: ${delivery['status']}',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            icon: const Icon(Icons.navigation),
                            label: const Text('To Pickup'),
                            onPressed: () => _launchMaps(pickupLat, pickupLng),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: ElevatedButton.icon(
                            icon: const Icon(Icons.navigation),
                            label: const Text('To Dest'),
                            onPressed: () => _launchMaps(destLat, destLng),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(child: Text('Error: $error')),
      ),
    );
  }
}
