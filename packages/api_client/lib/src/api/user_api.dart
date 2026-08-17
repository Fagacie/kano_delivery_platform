import 'package:dio/dio.dart';

class UserApi {
  final Dio _dio;

  UserApi({required Dio dio}) : _dio = dio;

  Future<Map<String, dynamic>> getProfile() async {
    final response = await _dio.get('/users/me');
    return response.data['data'];
  }

  Future<Map<String, dynamic>> updateProfile({
    String? firstName,
    String? lastName,
    String? email,
  }) async {
    final response = await _dio.put('/users/me', data: {
      if (firstName != null) 'firstName': firstName,
      if (lastName != null) 'lastName': lastName,
      if (email != null) 'email': email,
    });
    return response.data['data'];
  }
}
