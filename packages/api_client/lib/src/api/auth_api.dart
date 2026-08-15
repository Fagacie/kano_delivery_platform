import 'package:dio/dio.dart';

class AuthApi {
  final Dio dio;

  AuthApi({required this.dio});

  Future<Map<String, dynamic>> register({
    required String phone,
    String? email,
    required String password,
    required String firstName,
    required String lastName,
    required String role,
  }) async {
    final Map<String, dynamic> data = {
      'phone': phone,
      'password': password,
      'firstName': firstName,
      'lastName': lastName,
      'role': role,
    };
    if (email != null) data['email'] = email;

    final response = await dio.post('/auth/register', data: data);
    return response.data['data'];
  }

  Future<Map<String, dynamic>> login({
    required String phone,
    required String password,
  }) async {
    final response = await dio.post('/auth/login', data: {
      'phone': phone,
      'password': password,
    });
    return response.data['data'];
  }

  Future<Map<String, dynamic>> refresh({
    required String refreshToken,
  }) async {
    final response = await dio.post('/auth/refresh', data: {
      'refreshToken': refreshToken,
    });
    return response.data['data'];
  }

  Future<void> logout({String? refreshToken}) async {
    final Map<String, dynamic> data = {};
    if (refreshToken != null) data['refreshToken'] = refreshToken;

    await dio.post('/auth/logout', data: data);
  }

  Future<Map<String, dynamic>> forgotPassword({
    required String phone,
  }) async {
    final response = await dio.post('/auth/forgot-password', data: {
      'phone': phone,
    });
    return response.data['data'];
  }

  Future<Map<String, dynamic>> resetPassword({
    required String token,
    required String password,
  }) async {
    final response = await dio.post('/auth/reset-password', data: {
      'token': token,
      'password': password,
    });
    return response.data['data'];
  }
}
