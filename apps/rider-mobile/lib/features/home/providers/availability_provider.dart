import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/api_providers.dart';

class AvailabilityState {
  final String status; // 'ONLINE' or 'OFFLINE'
  final bool isLoading;
  final String? error;

  const AvailabilityState({
    this.status = 'OFFLINE',
    this.isLoading = false,
    this.error,
  });

  AvailabilityState copyWith({
    String? status,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) {
    return AvailabilityState(
      status: status ?? this.status,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class AvailabilityNotifier extends StateNotifier<AsyncValue<AvailabilityState>> {
  final Ref _ref;

  AvailabilityNotifier(this._ref) : super(const AsyncValue.loading()) {
    _fetchInitialAvailability();
  }

  Future<void> _fetchInitialAvailability() async {
    try {
      final riderApi = _ref.read(riderApiProvider);
      final data = await riderApi.getAvailability();
      state = AsyncValue.data(AvailabilityState(status: data['status'] ?? 'OFFLINE'));
    } catch (e) {
      state = AsyncValue.error(e, StackTrace.current);
    }
  }

  Future<bool> toggleAvailability() async {
    final currentState = state.value;
    if (currentState == null || currentState.isLoading) return false;

    final targetStatus = currentState.status == 'ONLINE' ? 'OFFLINE' : 'ONLINE';

    // Set loading
    state = AsyncValue.data(currentState.copyWith(isLoading: true, clearError: true));

    try {
      final riderApi = _ref.read(riderApiProvider);
      final data = await riderApi.updateAvailability(targetStatus);
      
      // Update with authoritative state from backend
      state = AsyncValue.data(currentState.copyWith(
        status: data['status'],
        isLoading: false,
      ));
      return true;
    } catch (e) {
      // Revert loading, preserve old status, set error
      state = AsyncValue.data(currentState.copyWith(
        isLoading: false,
        error: _parseError(e),
      ));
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

final availabilityProvider = StateNotifierProvider<AvailabilityNotifier, AsyncValue<AvailabilityState>>((ref) {
  return AvailabilityNotifier(ref);
});
