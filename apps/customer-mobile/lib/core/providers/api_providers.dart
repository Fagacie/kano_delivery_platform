import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:api_client/api_client.dart';

final tokenStorageProvider = Provider<TokenStorage>((ref) {
  return TokenStorage();
});

final apiClientProvider = Provider<ApiClient>((ref) {
  final tokenStorage = ref.watch(tokenStorageProvider);
  return ApiClient(storage: tokenStorage);
});

final userApiProvider = Provider<UserApi>((ref) {
  return ref.watch(apiClientProvider).users;
});

final addressApiProvider = Provider<AddressApi>((ref) {
  return ref.watch(apiClientProvider).addresses;
});

final deliveryApiProvider = Provider<DeliveryApi>((ref) {
  return ref.watch(apiClientProvider).deliveries;
});

final notificationApiProvider = Provider<NotificationApi>((ref) {
  return ref.watch(apiClientProvider).notifications;
});
