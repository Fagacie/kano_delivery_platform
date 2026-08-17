import 'package:dio/dio.dart';

class NotificationApi {
  final Dio dio;

  NotificationApi({required this.dio});

  Future<List<Map<String, dynamic>>> getNotifications() async {
    final response = await dio.get('/notifications');
    return List<Map<String, dynamic>>.from(response.data);
  }

  Future<int> getUnreadCount() async {
    final response = await dio.get('/notifications/unread-count');
    return response.data['count'] as int;
  }

  Future<void> markAsRead(String id) async {
    await dio.patch('/notifications/$id/read');
  }

  Future<void> markAllAsRead() async {
    await dio.patch('/notifications/read-all');
  }
}
