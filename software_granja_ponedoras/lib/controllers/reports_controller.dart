import 'package:flutter/foundation.dart';

import '../models/monthly_report.dart';
import '../services/api/api_client.dart';
import '../services/api/reports_api_service.dart';

class ReportsController extends ChangeNotifier {
  ReportsController(this._reportsApiService);

  final ReportsApiService _reportsApiService;

  bool _isLoading = false;
  String? _errorMessage;

  Map<String, dynamic> _dashboardSummary = const {};
  MonthlyReport? _monthlyReport;
  List<Map<String, dynamic>> _production = const [];
  List<Map<String, dynamic>> _salesByCategory = const [];
  List<Map<String, dynamic>> _salesByClientType = const [];
  List<Map<String, dynamic>> _batchProfitability = const [];
  List<Map<String, dynamic>> _ordersByStatus = const [];

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  Map<String, dynamic> get dashboardSummary => _dashboardSummary;
  MonthlyReport? get monthlyReport => _monthlyReport;
  List<Map<String, dynamic>> get production => _production;
  List<Map<String, dynamic>> get salesByCategory => _salesByCategory;
  List<Map<String, dynamic>> get salesByClientType => _salesByClientType;
  List<Map<String, dynamic>> get batchProfitability => _batchProfitability;
  List<Map<String, dynamic>> get ordersByStatus => _ordersByStatus;

  Future<void> loadReports({int? mes, int? anio}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final results = await Future.wait<dynamic>([
        _reportsApiService.getDashboardSummary(),
        _reportsApiService.getMonthlyReport(mes: mes, anio: anio),
        _reportsApiService.getProductionReport(),
        _reportsApiService.getSalesByCategoryReport(),
        _reportsApiService.getSalesByClientTypeReport(),
        _reportsApiService.getBatchProfitabilityReport(),
        _reportsApiService.getOrdersStatusReport(),
      ]);

      _dashboardSummary = Map<String, dynamic>.from(results[0] as Map);
      _monthlyReport = results[1] as MonthlyReport;
      _production = List<Map<String, dynamic>>.from(results[2] as List);
      _salesByCategory = List<Map<String, dynamic>>.from(results[3] as List);
      _salesByClientType = List<Map<String, dynamic>>.from(results[4] as List);
      _batchProfitability = List<Map<String, dynamic>>.from(results[5] as List);
      _ordersByStatus = List<Map<String, dynamic>>.from(results[6] as List);
    } on ApiException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'No se pudieron cargar los reportes';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refresh({int? mes, int? anio}) {
    return loadReports(mes: mes, anio: anio);
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}

