import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/availability_provider.dart';
import '../providers/offers_provider.dart';
import '../../deliveries/providers/active_delivery_provider.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final availabilityAsync = ref.watch(availabilityProvider);
    final offersAsync = ref.watch(offersProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          availabilityAsync.when(
            data: (availabilityState) {
              final isOnline = availabilityState.status == 'ONLINE';
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Row(
                  children: [
                    if (availabilityState.isLoading)
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    else
                      Text(
                        isOnline ? 'ONLINE' : 'OFFLINE',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: isOnline ? Colors.green : Colors.grey,
                        ),
                      ),
                    const SizedBox(width: 8),
                    Switch(
                      value: isOnline,
                      onChanged: availabilityState.isLoading
                          ? null
                          : (val) async {
                              final success = await ref
                                  .read(availabilityProvider.notifier)
                                  .toggleAvailability();
                              
                              if (!success) {
                                // We need to fetch the latest error state
                                final latestState = ref.read(availabilityProvider).value;
                                if (latestState?.error != null && context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text(latestState!.error!)),
                                  );
                                }
                              }
                            },
                      activeThumbColor: Colors.green,
                      inactiveThumbColor: Colors.grey,
                    ),
                  ],
                ),
              );
            },
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.0),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, st) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Center(
                child: IconButton(
                  icon: const Icon(Icons.refresh),
                  onPressed: () {
                    ref.invalidate(availabilityProvider);
                  },
                ),
              ),
            ),
          ),
        ],
      ),
      body: Consumer(
        builder: (context, ref, child) {
          final activeDeliveryAsync = ref.watch(activeDeliveryProvider);

          return activeDeliveryAsync.when(
            data: (activeDelivery) {
              if (activeDelivery != null) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.motorcycle, size: 80, color: Colors.blue),
                      const SizedBox(height: 16),
                      Text(
                        'Active Delivery',
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: Colors.blue),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Status: ${activeDelivery['status']}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton(
                        onPressed: () => context.go('/active-delivery'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                        ),
                        child: const Text('View Active Delivery', style: TextStyle(fontSize: 16)),
                      ),
                    ],
                  ),
                );
              }

              // Fallback to original offers view
              return offersAsync.when(
                data: (offers) {
                  if (offers.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.delivery_dining, size: 80, color: Colors.blueGrey),
                          const SizedBox(height: 16),
                          Text(
                            'No active jobs',
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Stay online to receive delivery requests',
                            style: TextStyle(color: Colors.grey),
                          ),
                        ],
                      ),
                    );
                  }

                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.notifications_active, size: 80, color: Colors.green),
                        const SizedBox(height: 16),
                        Text(
                          '${offers.length} Pending Offer${offers.length > 1 ? 's' : ''}',
                          style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: Colors.green),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () => context.go('/jobs'),
                          child: const Text('View Jobs'),
                        ),
                      ],
                    ),
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, st) => Center(child: Text('Error loading offers: $e')),
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, st) => Center(child: Text('Error loading active delivery: $e')),
          );
        },
      ),
    );
  }
}
