import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:api_client/api_client.dart';
import '../../../core/providers/api_providers.dart';
import '../domain/payment_model.dart';

final paymentApiProvider = Provider<PaymentApi>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return apiClient.payments;
});

class PaymentNotifier extends StateNotifier<AsyncValue<PaymentModel?>> {
  final PaymentApi _paymentApi;

  PaymentNotifier(this._paymentApi) : super(const AsyncValue.data(null));

  Future<Map<String, dynamic>> initializePayment(String deliveryId) async {
    state = const AsyncValue.loading();
    try {
      final result = await _paymentApi.initializePayment(deliveryId: deliveryId);
      state = const AsyncValue.data(null); // Wait for verification
      return result;
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      rethrow;
    }
  }

  Future<PaymentModel> verifyPayment(String paymentId) async {
    state = const AsyncValue.loading();
    try {
      final result = await _paymentApi.verifyPayment(paymentId);
      final payment = PaymentModel.fromJson(result);
      state = AsyncValue.data(payment);
      return payment;
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      rethrow;
    }
  }

  Future<void> fetchPayment(String paymentId) async {
    state = const AsyncValue.loading();
    try {
      final result = await _paymentApi.getPaymentStatus(paymentId);
      state = AsyncValue.data(PaymentModel.fromJson(result));
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }
}

final paymentProvider = StateNotifierProvider<PaymentNotifier, AsyncValue<PaymentModel?>>((ref) {
  return PaymentNotifier(ref.watch(paymentApiProvider));
});
