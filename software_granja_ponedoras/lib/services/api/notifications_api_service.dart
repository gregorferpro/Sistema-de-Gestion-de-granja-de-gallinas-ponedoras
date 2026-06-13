import '../../models/notification_item.dart';
import 'api_client.dart';

class NotificationsApiService {
  const NotificationsApiService(this._apiClient);

  final ApiClient _apiClient;

  Future<List<NotificationItem>> getNotifications() async {
    final response = await _apiClient.get('/notifications/?ordering=-created_at');
    final items = _extractList(response);
    return items
        .whereType<Map>()
        .map(
          (item) =>
              NotificationItem.fromJson(Map<String, dynamic>.from(item)),
        )
        .toList();
  }

  Future<NotificationItem> markRead(int id) async {
    final response = await _apiClient.patch('/notifications/$id/mark-read/');
    if (response is! Map) {
      throw const ApiException('Respuesta invalida del servidor');
    }
    return NotificationItem.fromJson(Map<String, dynamic>.from(response));
  }

  List<dynamic> _extractList(dynamic response) {
    if (response is List) return response;
    if (response is Map && response['results'] is List) {
      return response['results'] as List;
    }
    return const [];
  }
}
