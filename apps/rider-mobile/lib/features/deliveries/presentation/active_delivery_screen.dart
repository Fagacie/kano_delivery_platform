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

    // Listen for delivery completion to stop tracking
    ref.listen<AsyncValue<Map<String, dynamic>?>>(activeDeliveryProvider, (previous, next) {
      final status = next.valueOrNull?['status'];
      if (status == 'DELIVERED' || status == 'CANCELLED') {
        ref.read(riderLocationProvider.notifier).stopTracking();
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text('Active Delivery'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              ref.read(activeDeliveryProvider.notifier).refresh();
            },
          )
        ],
      ),
      body: deliveryAsync.when(
        data: (delivery) {
          if (delivery == null) {
            return const Center(child: Text('No active delivery found.'));
          }

          final status = delivery['status'] as String;
          final deliveryId = delivery['id'] as String;
          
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

          final isBeforePickup = status == 'RIDER_ASSIGNED' || status == 'RIDER_ARRIVING_PICKUP';
          final isTerminal = status == 'DELIVERED' || status == 'CANCELLED';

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
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black12,
                      blurRadius: 10,
                      offset: Offset(0, -2),
                    )
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Status: $status',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    if (!isTerminal)
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              icon: const Icon(Icons.navigation),
                              label: Text(isBeforePickup ? 'Navigate to Pickup' : 'Navigate to Destination'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
                                foregroundColor: Theme.of(context).colorScheme.onSecondaryContainer,
                                padding: const EdgeInsets.symmetric(vertical: 12),
                              ),
                              onPressed: () {
                                if (isBeforePickup) {
                                  _launchMaps(pickupLat, pickupLng);
                                } else {
                                  _launchMaps(destLat, destLng);
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                      
                    const SizedBox(height: 12),
                    
                    if (status == 'RIDER_ASSIGNED')
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () => ref.read(activeDeliveryProvider.notifier).markArriving(deliveryId),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Theme.of(context).colorScheme.primary,
                            foregroundColor: Theme.of(context).colorScheme.onPrimary,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                          child: const Text('I\'m Arriving', style: TextStyle(fontSize: 16)),
                        ),
                      ),
                      
                    if (status == 'RIDER_ARRIVING_PICKUP')
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () => ref.read(activeDeliveryProvider.notifier).confirmPickup(deliveryId),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Theme.of(context).colorScheme.primary,
                            foregroundColor: Theme.of(context).colorScheme.onPrimary,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                          child: const Text('Confirm Pickup', style: TextStyle(fontSize: 16)),
                        ),
                      ),
                      
                    if (status == 'PICKED_UP')
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () => ref.read(activeDeliveryProvider.notifier).startDelivery(deliveryId),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Theme.of(context).colorScheme.primary,
                            foregroundColor: Theme.of(context).colorScheme.onPrimary,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                          child: const Text('Start Delivery', style: TextStyle(fontSize: 16)),
                        ),
                      ),
                      
                    if (status == 'IN_TRANSIT')
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () => ref.read(activeDeliveryProvider.notifier).completeDelivery(deliveryId),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                          child: const Text('Complete Delivery', style: TextStyle(fontSize: 16)),
                        ),
                      ),
                      
                    if (isTerminal)
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: null,
                          style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
                          child: Text('Delivery $status', style: const TextStyle(fontSize: 16)),
                        ),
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
