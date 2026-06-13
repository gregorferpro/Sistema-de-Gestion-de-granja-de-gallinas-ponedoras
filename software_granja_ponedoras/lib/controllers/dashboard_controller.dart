import 'package:flutter/foundation.dart';

import '../services/api/dashboard_api_service.dart';

class DashboardController extends ChangeNotifier {
  DashboardController(this._dashboardService);

  final DashboardApiService _dashboardService;

  DashboardSummary? _summary;
  bool _isLoading = false;
  String? _errorMessage;

  DashboardSummary? get summary => _summary;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> loadDashboard() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _summary = await _dashboardService.fetchSummary();
    } catch (error) {
      _errorMessage = 'No se pudo cargar el dashboard: $error';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  List<DashboardMetric> get adminMetrics {
    final currentSummary = _summary;
    if (currentSummary == null) return const [];
    return _dashboardService.adminMetrics(currentSummary);
  }

  List<DashboardMetric> get operatorMetrics {
    final currentSummary = _summary;
    if (currentSummary == null) return const [];
    return _dashboardService.operatorMetrics(currentSummary);
  }
}
