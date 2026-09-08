import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../home/providers/offers_provider.dart';

class JobsScreen extends ConsumerWidget {
  const JobsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final offersAsync = ref.watch(offersProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Available Jobs'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              ref.read(offersProvider.notifier).refresh();
            },
          ),
        ],
      ),
      body: offersAsync.when(
        data: (offers) {
          if (offers.isEmpty) {
            return const Center(
              child: Text('No active job offers.'),
            );
          }
          return RefreshIndicator(
            onRefresh: () async {
              await ref.read(offersProvider.notifier).refresh();
            },
            child: ListView.builder(
              itemCount: offers.length,
              itemBuilder: (context, index) {
                final offer = offers[index];
                final delivery = offer['delivery'];
                final pickup = delivery['pickupAddress']['area'] ?? delivery['pickupAddress']['city'];
                final dropoff = delivery['destinationAddress']['area'] ?? delivery['destinationAddress']['city'];

                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: ListTile(
                    title: Text('Pickup: $pickup'),
                    subtitle: Text('Dropoff: $dropoff\nFee: ${delivery['currency']} ${delivery['quotedAmount']}'),
                    isThreeLine: true,
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      context.push('/jobs/offer/${offer['id']}');
                    },
                  ),
                );
              },
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('Error loading offers: $err'),
              ElevatedButton(
                onPressed: () => ref.read(offersProvider.notifier).refresh(),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
