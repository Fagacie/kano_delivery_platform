import 'package:dio/dio.dart';
import '../config/api_config.dart';
import '../storage/token_storage.dart';
import '../interceptors/auth_interceptor.dart';
import '../api/auth_api.dart';
import '../api/user_api.dart';
import '../api/address_api.dart';
import '../api/delivery_api.dart';
import '../api/notification_api.dart';
import '../api/payment_api.dart';
import '../api/rider_api.dart';
import '../realtime/realtime_client.dart';

class ApiClient {
  late final Dio dio;
  late final TokenStorage tokenStorage;
  late final AuthApi auth;
  late final UserApi users;
  late final AddressApi addresses;
  late final DeliveryApi deliveries;
  late final NotificationApi notifications;
  late final PaymentApi payments;
  late final RiderApi riders;
  late final RealtimeClient realtime;

  ApiClient({TokenStorage? storage}) {
    tokenStorage = storage ?? TokenStorage();
    
    dio = Dio(BaseOptions(
      baseUrl: ApiConfig.baseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ));

    // Add interceptors
    dio.interceptors.add(
      AuthInterceptor(
        tokenStorage: tokenStorage,
        dio: dio,
      ),
    );

    // Initialize APIs
    auth = AuthApi(dio: dio);
    users = UserApi(dio: dio);
    addresses = AddressApi(dio: dio);
    deliveries = DeliveryApi(dio: dio);
    notifications = NotificationApi(dio: dio);
    payments = PaymentApi(dio: dio);
    riders = RiderApi(dio: dio);
    
    // WebSockets run on the same base URL (e.g. http -> ws connection handled by socket.io)
    realtime = RealtimeClient(baseUrl: ApiConfig.baseUrl);
  }

  /// Health check endpoint to verify backend connectivity
  Future<bool> checkHealth() async {
    try {
      final response = await dio.get('/health');
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }
}
