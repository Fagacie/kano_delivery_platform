import 'package:dio/dio.dart';
import '../storage/token_storage.dart';
import '../config/api_config.dart';

class AuthInterceptor extends Interceptor {
  final TokenStorage tokenStorage;
  final Dio dio;

  // We need a separate Dio instance for refreshing to avoid recursive interceptors
  final Dio _refreshDio;

  AuthInterceptor({
    required this.tokenStorage,
    required this.dio,
  }) : _refreshDio = Dio(BaseOptions(baseUrl: ApiConfig.baseUrl));

  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    // Add authorization header if token exists
    final accessToken = await tokenStorage.getAccessToken();
    if (accessToken != null) {
      options.headers['Authorization'] = 'Bearer $accessToken';
    }

    return handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    // Check if the error is a 401 Unauthorized
    if (err.response?.statusCode == 401) {
      // Try to refresh token
      final refreshToken = await tokenStorage.getRefreshToken();
      if (refreshToken != null) {
        try {
          // Attempt to get a new access token
          final response = await _refreshDio.post(
            '/auth/refresh',
            data: {'refreshToken': refreshToken},
          );

          if (response.statusCode == 200 && response.data['success'] == true) {
            // Save new tokens
            final data = response.data['data'];
            final newAccessToken = data['accessToken'];
            final newRefreshToken = data['refreshToken'];

            await tokenStorage.saveTokens(
              accessToken: newAccessToken,
              refreshToken: newRefreshToken,
            );

            // Retry the original request
            final opts = err.requestOptions;
            opts.headers['Authorization'] = 'Bearer $newAccessToken';
            
            // Re-execute the request
            final retryResponse = await dio.fetch(opts);
            return handler.resolve(retryResponse);
          }
        } catch (e) {
          // If refresh fails, clear tokens and pass the error along
          await tokenStorage.clearTokens();
        }
      } else {
        // No refresh token available, clear any remaining tokens
        await tokenStorage.clearTokens();
      }
    }

    return handler.next(err);
  }
}
