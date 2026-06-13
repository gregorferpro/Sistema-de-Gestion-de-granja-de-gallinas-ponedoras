import 'package:flutter/foundation.dart';

import '../models/notification_item.dart';
import '../services/api/api_client.dart';
import '../services/api/notifications_api_service.dart';

class NotificationsController extends ChangeNotifier {
  NotificationsController(this._notificationsApiService);

  final NotificationsApiService _notificationsApiService;

  List<NotificationItem> _notifications = const [];
  bool _isLoading = false;
  bool _isSaving = false;
  String? _errorMessage;

  List<NotificationItem> get notifications => _notifications;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;
  int get unreadCount => _notifications.where((item) => !item.read).length;

  Future<void> loadNotifications({bool silent = false}) async {
    if (!silent) {
      _isLoading = true;
      notifyListeners();
    }
    _errorMessage = null;

    try {
      _notifications = await _notificationsApiService.getNotifications();
    } on ApiException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'No se pudieron cargar las notificaciones';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> markAsRead(int notificationId) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final updated = await _notificationsApiService.markRead(notificationId);
      _notifications = _notifications
          .map((item) => item.id == updated.id ? updated : item)
          .toList();
      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return false;
    } catch (_) {
      _errorMessage = 'No se pudo actualizar la notificacion';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }
}
