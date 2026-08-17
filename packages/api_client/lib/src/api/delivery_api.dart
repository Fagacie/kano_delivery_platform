import 'package:dio/dio.dart';

class DeliveryApi {
  final Dio _dio;

  DeliveryApi({required Dio dio}) : _dio = dio;

  Future<Map<String, dynamic>> createDelivery({
    required String pickupAddressId,
    required String destinationAddressId,
    required String packageDescription,
    String? packageCategory,
    required String packageSize,
    double? packageWeightKg,
    double? packageValue,
    bool fragile = false,
    String priority = 'STANDARD',
  }) async {
    final response = await _dio.post('/deliveries', data: {
      'pickupAddressId': pickupAddressId,
      'destinationAddressId': destinationAddressId,
      'packageDescription': packageDescription,
      if (packageCategory != null) 'packageCategory': packageCategory,
      'packageSize': packageSize,
      if (packageWeightKg != null) 'packageWeightKg': packageWeightKg,
      if (packageValue != null) 'packageValue': packageValue,
      'fragile': fragile,
      'priority': priority,
    });
    return response.data['data'];
  }

  Future<List<dynamic>> getDeliveries() async {
    final response = await _dio.get('/deliveries');
    return response.data['data'] as List<dynamic>;
  }

  Future<Map<String, dynamic>> getDelivery(String id) async {
    final response = await _dio.get('/deliveries/$id');
    return response.data['data'];
  }

  Future<Map<String, dynamic>> cancelDelivery(String id) async {
    final response = await _dio.patch('/deliveries/$id/cancel');
    return response.data['data'];
  }

  Future<Map<String, dynamic>?> getDeliveryTracking(String id) async {
    final response = await _dio.get('/deliveries/$id/tracking');
    return response.data['data'];
  }
}
