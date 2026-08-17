import 'package:dio/dio.dart';

class AddressApi {
  final Dio _dio;

  AddressApi({required Dio dio}) : _dio = dio;

  Future<List<dynamic>> getAddresses() async {
    final response = await _dio.get('/addresses');
    return response.data['data'] as List<dynamic>;
  }

  Future<Map<String, dynamic>> createAddress({
    String? label,
    required String addressLine,
    String? area,
    required String city,
    required String state,
    required double latitude,
    required double longitude,
    String? instructions,
  }) async {
    final response = await _dio.post('/addresses', data: {
      if (label != null) 'label': label,
      'addressLine': addressLine,
      if (area != null) 'area': area,
      'city': city,
      'state': state,
      'latitude': latitude,
      'longitude': longitude,
      if (instructions != null) 'instructions': instructions,
    });
    return response.data['data'];
  }

  Future<Map<String, dynamic>> updateAddress(
    String id, {
    String? label,
    String? addressLine,
    String? area,
    String? city,
    String? state,
    double? latitude,
    double? longitude,
    String? instructions,
  }) async {
    final response = await _dio.put('/addresses/$id', data: {
      if (label != null) 'label': label,
      if (addressLine != null) 'addressLine': addressLine,
      if (area != null) 'area': area,
      if (city != null) 'city': city,
      if (state != null) 'state': state,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      if (instructions != null) 'instructions': instructions,
    });
    return response.data['data'];
  }

  Future<void> deleteAddress(String id) async {
    await _dio.delete('/addresses/$id');
  }
}
