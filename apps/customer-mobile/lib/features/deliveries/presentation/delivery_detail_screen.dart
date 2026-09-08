import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../core/providers/api_providers.dart';
import '../domain/delivery_model.dart';
import '../providers/delivery_provider.dart';
import '../providers/tracking_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../payments/data/payment_provider.dart';

class DeliveryDetailScreen extends ConsumerStatefulWidget {
  final String deliveryId;

  const DeliveryDetailScreen({super.key, required this.deliveryId});

  @override
  ConsumerState<DeliveryDetailScreen> createState() =>
      _DeliveryDetailScreenState();
}

class _DeliveryDetailScreenState extends ConsumerState<DeliveryDetailScreen> {
  late Future<Delivery> _deliveryFuture;
  bool _isCancelling = false;
  bool _isPaying = false;
  StreamSubscription? _realtimeSub;

  @override
  void initState() {
    super.initState();
    _deliveryFuture = _fetchDelivery();
    
    final realtime = ref.read(apiClientProvider).realtime;
    realtime.joinDelivery(widget.deliveryId);
    
    _realtimeSub = realtime.deliveryEventStream.listen((event) {
      final payload = event['payload'];
      if (payload != null && payload['deliveryId'] == widget.deliveryId) {
        if (event['type'] != 'RIDER_LOCATION_UPDATED') {
          // Status change event, refresh delivery
          if (mounted) {
            setState(() {
              _deliveryFuture = _fetchDelivery();
            });
          }
        }
      }
    });
  }

  @override
  void dispose() {
    _realtimeSub?.cancel();
    ref.read(apiClientProvider).realtime.leaveDelivery(widget.deliveryId);
    super.dispose();
  }

  Future<Delivery> _fetchDelivery() async {
    final deliveryApi = ref.read(deliveryApiProvider);
    final data = await deliveryApi.getDelivery(widget.deliveryId);
    return Delivery.fromJson(data);
  }

  Future<void> _cancelDelivery() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel Delivery'),
        content: const Text(
          'Are you sure you want to cancel this delivery request?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('No'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Yes, Cancel'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isCancelling = true);
    try {
      await ref
          .read(deliveryListProvider.notifier)
          .cancelDelivery(widget.deliveryId);
      if (mounted) {
        setState(() {
          _deliveryFuture = _fetchDelivery();
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Delivery cancelled successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Failed to cancel: $e')));
      }
    } finally {
      if (mounted) setState(() => _isCancelling = false);
    }
  }

  Future<void> _payForDelivery() async {
    setState(() => _isPaying = true);
    try {
      final result = await ref
          .read(paymentProvider.notifier)
          .initializePayment(widget.deliveryId);
      final authUrl = result['authorizationUrl'];
      final paymentId = result['paymentId'];

      if (authUrl != null) {
        final uri = Uri.parse(authUrl);
        if (await canLaunchUrl(uri)) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
          
          if (mounted) {
            final verify = await showDialog<bool>(
              context: context,
              barrierDismissible: false,
              builder: (context) => AlertDialog(
                title: const Text('Complete Payment'),
                content: const Text(
                  'Please complete the payment in your browser. Once done, click "Verify Payment" below.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    child: const Text('Cancel / Try Later'),
                  ),
                  ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      foregroundColor: Theme.of(context).colorScheme.onPrimary,
                    ),
                    child: const Text('Verify Payment'),
                  ),
                ],
              ),
            );

            if (verify == true) {
              await ref.read(paymentProvider.notifier).verifyPayment(paymentId);
              setState(() {
                _deliveryFuture = _fetchDelivery();
              });
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Payment verified successfully!')),
                );
              }
            }
          }
        } else {
          throw Exception('Could not launch payment URL');
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Payment failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isPaying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Delivery Details')),
      body: FutureBuilder<Delivery>(
        future: _deliveryFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          final delivery = snapshot.data!;
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Status Header
                Center(
                  child: Column(
                    children: [
                      _statusIcon(delivery.status),
                      const SizedBox(height: 8),
                      Text(
                        delivery.displayStatus,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (delivery.priority == 'EXPRESS')
                        Container(
                          margin: const EdgeInsets.only(top: 8),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.orange.shade100,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'EXPRESS DELIVERY',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.orange.shade800,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Quotation
                if (delivery.quotedAmount != null)
                  Card(
                    color: Theme.of(context).colorScheme.primaryContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Quoted Price',
                            style: TextStyle(fontSize: 16),
                          ),
                          Text(
                            '${delivery.currency} ${delivery.quotedAmount!.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (delivery.status == 'QUOTED' && delivery.quotedAmount != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _isPaying ? null : _payForDelivery,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Theme.of(context).colorScheme.primary,
                          foregroundColor: Theme.of(context).colorScheme.onPrimary,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        child: _isPaying
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('Pay Now', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ),
                if (delivery.status == 'CONFIRMED')
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.purple.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.purple.shade200),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.check_circle, color: Colors.purple.shade700),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Payment confirmed! Awaiting processing.',
                              style: TextStyle(color: Colors.purple.shade900, fontWeight: FontWeight.w500),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (delivery.status == 'SEARCHING_RIDER')
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.indigo.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.indigo.shade200),
                      ),
                      child: Row(
                        children: [
                          const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Text(
                              'Finding a rider for your delivery...',
                              style: TextStyle(color: Colors.indigo.shade900, fontWeight: FontWeight.w500),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (delivery.rider != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Card(
                      color: Colors.blue.shade50,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(color: Colors.blue.shade200),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: Colors.blue.shade200,
                              child: const Icon(Icons.person, color: Colors.white),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${delivery.rider!['firstName']} ${delivery.rider!['lastName']}',
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                  ),
                                  Text(
                                    'Vehicle: ${delivery.rider!['vehicleType']}',
                                    style: TextStyle(color: Colors.grey.shade700),
                                  ),
                                ],
                              ),
                            ),
                            if (delivery.rider!['rating'] != null)
                              Row(
                                children: [
                                  const Icon(Icons.star, color: Colors.orange, size: 20),
                                  const SizedBox(width: 4),
                                  Text(
                                    double.tryParse(delivery.rider!['rating'].toString())?.toStringAsFixed(1) ?? '',
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 16),

                // Addresses
                _SectionTitle(title: 'Pickup'),
                _AddressCard(
                  icon: Icons.location_on,
                  iconColor: Colors.green,
                  address: delivery.pickupAddress,
                ),
                const SizedBox(height: 12),
                _SectionTitle(title: 'Destination'),
                _AddressCard(
                  icon: Icons.flag,
                  iconColor: Colors.red,
                  address: delivery.destinationAddress,
                ),
                const SizedBox(height: 16),

                // Map View
                if (delivery.isActive || delivery.status == 'DELIVERED') ...[
                  _SectionTitle(
                    title: ['PICKED_UP', 'IN_TRANSIT', 'ARRIVING_DESTINATION'].contains(delivery.status) 
                      ? 'Live Tracking' 
                      : 'Route',
                  ),
                  SizedBox(
                    height: 250,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: _DeliveryMap(delivery: delivery),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Package Info
                _SectionTitle(title: 'Package Details'),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        _InfoRow(
                          label: 'Description',
                          value: delivery.packageDescription,
                        ),
                        if (delivery.packageCategory != null)
                          _InfoRow(
                            label: 'Category',
                            value: delivery.packageCategory!,
                          ),
                        _InfoRow(label: 'Size', value: delivery.packageSize),
                        if (delivery.packageWeightKg != null)
                          _InfoRow(
                            label: 'Weight',
                            value:
                                '${delivery.packageWeightKg!.toStringAsFixed(1)} kg',
                          ),
                        if (delivery.packageValue != null)
                          _InfoRow(
                            label: 'Declared Value',
                            value:
                                '₦${delivery.packageValue!.toStringAsFixed(2)}',
                          ),
                        _InfoRow(
                          label: 'Fragile',
                          value: delivery.fragile ? 'Yes' : 'No',
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Timeline
                _SectionTitle(title: 'Timeline'),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        _TimelineRow(
                          label: 'Requested',
                          time: delivery.requestedAt,
                        ),
                        if (delivery.confirmedAt != null)
                          _TimelineRow(
                            label: 'Confirmed',
                            time: delivery.confirmedAt!,
                          ),
                        if (delivery.assignedAt != null)
                          _TimelineRow(
                            label: 'Rider Assigned',
                            time: delivery.assignedAt!,
                          ),
                        if (delivery.arrivingAt != null)
                          _TimelineRow(
                            label: 'Arriving at Pickup',
                            time: delivery.arrivingAt!,
                          ),
                        if (delivery.pickedUpAt != null)
                          _TimelineRow(
                            label: 'Picked Up',
                            time: delivery.pickedUpAt!,
                          ),
                        if (delivery.inTransitAt != null)
                          _TimelineRow(
                            label: 'In Transit',
                            time: delivery.inTransitAt!,
                          ),
                        if (delivery.deliveredAt != null)
                          _TimelineRow(
                            label: 'Delivered',
                            time: delivery.deliveredAt!,
                          ),
                        if (delivery.cancelledAt != null)
                          _TimelineRow(
                            label: 'Cancelled',
                            time: delivery.cancelledAt!,
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Cancel Button
                if (delivery.isCancellable)
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: _isCancelling ? null : _cancelDelivery,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        side: const BorderSide(color: Colors.red),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: _isCancelling
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.red,
                              ),
                            )
                          : const Text('Cancel Delivery'),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _statusIcon(String status) {
    IconData iconData;
    Color color;
    switch (status) {
      case 'DELIVERED':
        iconData = Icons.check_circle;
        color = Colors.green;
        break;
      case 'CANCELLED':
      case 'FAILED':
        iconData = Icons.cancel;
        color = Colors.red;
        break;
      case 'IN_TRANSIT':
      case 'PICKED_UP':
      case 'ARRIVING_DESTINATION':
        iconData = Icons.local_shipping;
        color = Colors.blue;
        break;
      case 'CONFIRMED':
        iconData = Icons.verified;
        color = Colors.purple;
        break;
      case 'SEARCHING_RIDER':
        iconData = Icons.person_search;
        color = Colors.indigo;
        break;
      case 'RIDER_ASSIGNED':
      case 'RIDER_ARRIVING_PICKUP':
        iconData = Icons.motorcycle;
        color = Colors.indigo;
        break;
      default:
        iconData = Icons.hourglass_top;
        color = Colors.orange;
    }
    return Icon(iconData, size: 64, color: color);
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium
            ?.copyWith(fontWeight: FontWeight.bold),
      ),
    );
  }
}

class _AddressCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final DeliveryAddress? address;

  const _AddressCard({
    required this.icon,
    required this.iconColor,
    this.address,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(icon, color: iconColor),
        title: Text(address?.addressLine ?? 'Unknown'),
        subtitle: Text(address?.shortDisplay ?? ''),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Colors.grey.shade600)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  final String label;
  final DateTime time;
  const _TimelineRow({required this.label, required this.time});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
          Text(
            '${time.day}/${time.month}/${time.year} ${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}',
            style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _DeliveryMap extends ConsumerStatefulWidget {
  final Delivery delivery;
  const _DeliveryMap({required this.delivery});

  @override
  ConsumerState<_DeliveryMap> createState() => _DeliveryMapState();
}

class _DeliveryMapState extends ConsumerState<_DeliveryMap> {
  GoogleMapController? _mapController;
  bool _isMapCreated = false;

  @override
  Widget build(BuildContext context) {
    final trackingState = ref.watch(trackingProvider(widget.delivery.id));
    final riderLocation = trackingState.valueOrNull;

    final markers = <Marker>{};

    final pickup = widget.delivery.pickupAddress;
    if (pickup != null && pickup.latitude != null && pickup.longitude != null) {
      markers.add(
        Marker(
          markerId: const MarkerId('pickup'),
          position: LatLng(pickup.latitude!, pickup.longitude!),
          icon: BitmapDescriptor.defaultMarkerWithHue(
            BitmapDescriptor.hueGreen,
          ),
          infoWindow: const InfoWindow(title: 'Pickup'),
        ),
      );
    }

    final dest = widget.delivery.destinationAddress;
    if (dest != null && dest.latitude != null && dest.longitude != null) {
      markers.add(
        Marker(
          markerId: const MarkerId('destination'),
          position: LatLng(dest.latitude!, dest.longitude!),
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
          infoWindow: const InfoWindow(title: 'Destination'),
        ),
      );
    }

    if (riderLocation != null) {
      markers.add(
        Marker(
          markerId: const MarkerId('rider'),
          position: LatLng(riderLocation.latitude, riderLocation.longitude),
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
          infoWindow: const InfoWindow(title: 'Rider'),
        ),
      );
    }

    if (_isMapCreated && _mapController != null) {
      _updateCamera(markers);
    }

    final initialTarget =
        pickup != null && pickup.latitude != null && pickup.longitude != null
        ? LatLng(pickup.latitude!, pickup.longitude!)
        : const LatLng(0, 0);

    return Stack(
      children: [
        GoogleMap(
          initialCameraPosition: CameraPosition(
            target: initialTarget,
            zoom: 14,
          ),
          markers: markers,
          onMapCreated: (controller) {
            _mapController = controller;
            _isMapCreated = true;
            _updateCamera(markers);
          },
          myLocationEnabled: false,
          myLocationButtonEnabled: false,
          zoomControlsEnabled: true,
        ),
        if (trackingState.isLoading && riderLocation == null)
          const Positioned(
            top: 8,
            right: 8,
            child: CircleAvatar(
              backgroundColor: Colors.white,
              radius: 16,
              child: SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          ),
        if (riderLocation != null && DateTime.now().difference(riderLocation.recordedAt) > const Duration(minutes: 2))
          Positioned(
            top: 8,
            left: 8,
            right: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.orange.shade100,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange),
              ),
              child: Row(
                children: [
                  const Icon(Icons.warning_amber_rounded, color: Colors.orange),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Rider location may be outdated. Last updated ${DateTime.now().difference(riderLocation.recordedAt).inMinutes}m ago.',
                      style: TextStyle(color: Colors.orange.shade900, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  void _updateCamera(Set<Marker> markers) {
    if (markers.isEmpty) return;

    if (markers.length == 1) {
      _mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(markers.first.position, 14),
      );
      return;
    }

    double minLat = markers.first.position.latitude;
    double minLng = markers.first.position.longitude;
    double maxLat = markers.first.position.latitude;
    double maxLng = markers.first.position.longitude;

    for (final marker in markers) {
      if (marker.position.latitude < minLat) {
        minLat = marker.position.latitude;
      }
      if (marker.position.longitude < minLng) {
        minLng = marker.position.longitude;
      }
      if (marker.position.latitude > maxLat) {
        maxLat = marker.position.latitude;
      }
      if (marker.position.longitude > maxLng) {
        maxLng = marker.position.longitude;
      }
    }

    final bounds = LatLngBounds(
      southwest: LatLng(minLat, minLng),
      northeast: LatLng(maxLat, maxLng),
    );

    // Provide some padding so markers aren't exactly on the edge
    _mapController?.animateCamera(CameraUpdate.newLatLngBounds(bounds, 50.0));
  }
}
