import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/api_providers.dart';

final profileProvider = FutureProvider.autoDispose<Map<String, dynamic>>((ref) async {
  final riderApi = ref.watch(riderApiProvider);
  return await riderApi.getMyProfile();
});
