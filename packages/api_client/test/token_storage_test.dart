import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:api_client/src/storage/token_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('TokenStorage', () {
    late TokenStorage storage;

    setUp(() {
      FlutterSecureStorage.setMockInitialValues({});
      storage = TokenStorage();
    });

    test('should save and get access and refresh tokens', () async {
      await storage.saveTokens(
        accessToken: 'access_123',
        refreshToken: 'refresh_456',
      );

      final accessToken = await storage.getAccessToken();
      final refreshToken = await storage.getRefreshToken();
      final hasTokens = await storage.hasTokens();

      expect(accessToken, 'access_123');
      expect(refreshToken, 'refresh_456');
      expect(hasTokens, true);
    });

    test('should return null if no tokens', () async {
      final accessToken = await storage.getAccessToken();
      final refreshToken = await storage.getRefreshToken();
      final hasTokens = await storage.hasTokens();

      expect(accessToken, null);
      expect(refreshToken, null);
      expect(hasTokens, false);
    });

    test('should clear tokens', () async {
      await storage.saveTokens(
        accessToken: 'access_123',
        refreshToken: 'refresh_456',
      );

      await storage.clearTokens();

      final accessToken = await storage.getAccessToken();
      final refreshToken = await storage.getRefreshToken();
      final hasTokens = await storage.hasTokens();

      expect(accessToken, null);
      expect(refreshToken, null);
      expect(hasTokens, false);
    });
  });
}
