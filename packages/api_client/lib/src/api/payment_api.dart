import 'package:dio/dio.dart';

class PaymentApi {
  final Dio dio;

  PaymentApi({required this.dio});

  Future<Map<String, dynamic>> initializePayment({required String deliveryId}) async {
    final response = await dio.post(
      '/payments/initialize',
      data: {'deliveryId': deliveryId},
    );
    return response.data;
  }

  Future<Map<String, dynamic>> getPaymentStatus(String paymentId) async {
    final response = await dio.get('/payments/$paymentId');
    return response.data;
  }

  Future<Map<String, dynamic>> verifyPayment(String paymentId) async {
    final response = await dio.post('/payments/$paymentId/verify');
    return response.data;
  }
}
