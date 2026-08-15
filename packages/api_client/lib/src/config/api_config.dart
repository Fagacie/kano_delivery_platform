import 'dart:io';

class ApiConfig {
  /// Base URL for the NestJS backend.
  static String get baseUrl {
    // Determine the environment-appropriate base URL
    // For Android emulator, localhost is 10.0.2.2.
    // For iOS simulator and other platforms, localhost works.
    
    // Check if we are running in a development environment.
    // In a real application, this might be controlled by Dart defines
    // (e.g., const bool isProd = bool.fromEnvironment('dart.vm.product');)
    const bool isProd = bool.fromEnvironment('dart.vm.product');

    if (isProd) {
      return 'https://api.kanodelivery.com/api/v1'; // Future production URL
    }

    try {
      if (Platform.isAndroid) {
        return 'http://10.0.2.2:3000/api/v1';
      }
    } catch (e) {
      // Platform is not supported on web
    }

    return 'http://localhost:3000/api/v1';
  }
}
