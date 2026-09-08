import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:api_client/api_client.dart';

import 'api_providers.dart';

enum AuthStatus { initial, unauthenticated, authenticated }

class AuthState {
  final AuthStatus status;
  final bool isLoading;
  final String? error;

  const AuthState({
    this.status = AuthStatus.initial,
    this.isLoading = false,
    this.error,
  });

  AuthState copyWith({
    AuthStatus? status,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  final ApiClient _apiClient;
  final TokenStorage _tokenStorage;

  AuthNotifier(this._apiClient, this._tokenStorage) : super(const AuthState()) {
    _initialize();
  }

  Future<void> _initialize() async {
    state = state.copyWith(isLoading: true);
    final hasTokens = await _tokenStorage.hasTokens();
    if (hasTokens) {
      final token = await _tokenStorage.getAccessToken();
      if (token != null) _apiClient.realtime.connect(token);
    }
    state = state.copyWith(
      status: hasTokens ? AuthStatus.authenticated : AuthStatus.unauthenticated,
      isLoading: false,
    );
  }

  Future<void> login(String phone, String password) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final data = await _apiClient.auth.login(
        phone: phone,
        password: password,
      );
      final accessToken = data['accessToken'];
      final refreshToken = data['refreshToken'];

      if (accessToken != null && refreshToken != null) {
        await _tokenStorage.saveTokens(
          accessToken: accessToken,
          refreshToken: refreshToken,
        );
        _apiClient.realtime.connect(accessToken);
        state = state.copyWith(
          status: AuthStatus.authenticated,
          isLoading: false,
        );
      } else {
        state = state.copyWith(
          error: 'Invalid token response',
          isLoading: false,
        );
      }
    } catch (e) {
      state = state.copyWith(error: _parseError(e), isLoading: false);
    }
  }

  Future<void> register({
    required String firstName,
    required String lastName,
    required String phone,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final data = await _apiClient.auth.register(
        firstName: firstName,
        lastName: lastName,
        phone: phone,
        password: password,
        role: 'CUSTOMER',
      );
      final accessToken = data['accessToken'];
      final refreshToken = data['refreshToken'];

      if (accessToken != null && refreshToken != null) {
        await _tokenStorage.saveTokens(
          accessToken: accessToken,
          refreshToken: refreshToken,
        );
        _apiClient.realtime.connect(accessToken);
        state = state.copyWith(
          status: AuthStatus.authenticated,
          isLoading: false,
        );
      } else {
        state = state.copyWith(
          error: 'Invalid token response',
          isLoading: false,
        );
      }
    } catch (e) {
      state = state.copyWith(error: _parseError(e), isLoading: false);
    }
  }

  Future<void> logout() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final refreshToken = await _tokenStorage.getRefreshToken();
      if (refreshToken != null) {
        await _apiClient.auth.logout(refreshToken: refreshToken);
      }
    } catch (e) {
      // Ignore API errors on logout
    } finally {
      await _tokenStorage.clearTokens();
      _apiClient.realtime.disconnect();
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        isLoading: false,
      );
    }
  }

  Future<bool> forgotPassword(String phone) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await _apiClient.auth.forgotPassword(phone: phone);
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(error: _parseError(e), isLoading: false);
      return false;
    }
  }

  Future<bool> resetPassword(String token, String password) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await _apiClient.auth.resetPassword(token: token, password: password);
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(error: _parseError(e), isLoading: false);
      return false;
    }
  }

  String _parseError(dynamic e) {
    if (e.toString().contains('DioException')) {
      final dioError = e as dynamic;
      if (dioError.response != null && dioError.response?.data != null) {
        final data = dioError.response?.data;
        if (data is Map && data.containsKey('message')) {
          final message = data['message'];
          if (message is List) return message.join(', ');
          return message.toString();
        }
      }
    }
    return e.toString();
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  final tokenStorage = ref.watch(tokenStorageProvider);
  return AuthNotifier(apiClient, tokenStorage);
});
