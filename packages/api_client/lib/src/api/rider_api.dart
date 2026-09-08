import 'package:dio/dio.dart';

class RiderApi {
  final Dio dio;

  RiderApi({required this.dio});

  Future<Map<String, dynamic>> getMyProfile() async {
    final response = await dio.get('/riders/me');
    return response.data['data'];
  }

  Future<Map<String, dynamic>> getAvailability() async {
    final response = await dio.get('/riders/me/availability');
    return response.data['data'];
  }

  Future<Map<String, dynamic>> updateAvailability(String status) async {
    final response = await dio.patch(
      '/riders/me/availability',
      data: {'status': status},
    );
    return response.data['data'];
  }

  Future<List<dynamic>> getOffers() async {
    final response = await dio.get('/riders/me/offers');
    return response.data['data'];
  }

  Future<Map<String, dynamic>> getOffer(String id) async {
    final response = await dio.get('/riders/me/offers/$id');
    return response.data['data'];
  }

  Future<Map<String, dynamic>> acceptOffer(String id) async {
    final response = await dio.post('/riders/me/offers/$id/accept');
    return response.data;
  }

  Future<Map<String, dynamic>> rejectOffer(String id) async {
    final response = await dio.post('/riders/me/offers/$id/reject');
    return response.data;
  }

  Future<Map<String, dynamic>> updateLocation({
    required String deliveryId,
    required double latitude,
    required double longitude,
    double? accuracyM,
  }) async {
    final data = {
      'deliveryId': deliveryId,
      'latitude': latitude,
      'longitude': longitude,
    };
    if (accuracyM != null) {
      data['accuracyM'] = accuracyM;
    }
    
    final response = await dio.post(
      '/riders/me/location',
      data: data,
    );
    return response.data;
  }

  Future<Map<String, dynamic>?> getActiveDelivery() async {
    final response = await dio.get('/riders/me/deliveries/active');
    return response.data['data'];
  }

  Future<void> markArriving(String deliveryId) async {
    await dio.post('/riders/me/deliveries/$deliveryId/arriving');
  }

  Future<void> confirmPickup(String deliveryId) async {
    await dio.post('/riders/me/deliveries/$deliveryId/pickup');
  }

  Future<void> startDelivery(String deliveryId) async {
    await dio.post('/riders/me/deliveries/$deliveryId/start');
  }

  Future<void> completeDelivery(String deliveryId) async {
    await dio.post('/riders/me/deliveries/$deliveryId/complete');
  }
}
