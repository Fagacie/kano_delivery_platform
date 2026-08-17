import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/api_providers.dart';

final profileProvider =
    AsyncNotifierProvider<ProfileNotifier, Map<String, dynamic>?>(() {
      return ProfileNotifier();
    });

class ProfileNotifier extends AsyncNotifier<Map<String, dynamic>?> {
  @override
  Future<Map<String, dynamic>?> build() async {
    return _fetchProfile();
  }

  Future<Map<String, dynamic>?> _fetchProfile() async {
    try {
      final userApi = ref.read(userApiProvider);
      final profile = await userApi.getProfile();
      return profile;
    } catch (e) {
      // In a real app, handle specific API errors (401, etc.)
      rethrow;
    }
  }

  Future<void> updateProfile({
    String? firstName,
    String? lastName,
    String? email,
  }) async {
    state = const AsyncValue.loading();
    try {
      final userApi = ref.read(userApiProvider);
      final updatedProfile = await userApi.updateProfile(
        firstName: firstName,
        lastName: lastName,
        email: email,
      );
      state = AsyncValue.data(updatedProfile);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}
