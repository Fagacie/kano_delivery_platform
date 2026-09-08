import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/api_providers.dart';

final activeDeliveryProvider = FutureProvider.autoDispose<Map<String, dynamic>?>((ref) async {
  final riderApi = ref.watch(riderApiProvider);
  return riderApi.getActiveDelivery();
});
