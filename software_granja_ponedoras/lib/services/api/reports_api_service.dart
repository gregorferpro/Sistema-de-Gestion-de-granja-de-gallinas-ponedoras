import '../../models/monthly_report.dart';
import 'api_client.dart';

class ReportsApiService {
  const ReportsApiService(this._apiClient);

  final ApiClient _apiClient;

  Future<Map<String, dynamic>> getDashboardSummary() async {
    final response = await _apiClient.get('/dashboard/summary/');
    if (response is! Map) {
      throw const ApiException('Respuesta inválida del servidor');
    }
    return Map<String, dynamic>.from(response);
  }

  Future<MonthlyReport> getMonthlyReport({int? mes, int? anio}) async {
    final queryParameters = <String, String>{};
    if (mes != null) queryParameters['mes'] = mes.toString();
    if (anio != null) queryParameters['anio'] = anio.toString();

    final endpoint = _withQuery('/reports/monthly/', queryParameters);
    final response = await _apiClient.get(endpoint);
    if (response is! Map) {
      throw const ApiException('Respuesta inválida del servidor');
    }
    return MonthlyReport.fromJson(Map<String, dynamic>.from(response));
  }

  Future<List<Map<String, dynamic>>> getProductionReport({int? loteId}) async {
    final queryParameters = <String, String>{};
    if (loteId != null) queryParameters['lote'] = loteId.toString();

    final endpoint = _withQuery('/reports/production/', queryParameters);
    return _getMapList(endpoint);
  }

  Future<List<Map<String, dynamic>>> getSalesByCategoryReport() {
    return _getMapList('/reports/sales-by-categoria/');
  }

  Future<List<Map<String, dynamic>>> getSalesByClientTypeReport() {
    return _getMapList('/reports/sales-by-client-type/');
  }

  Future<List<Map<String, dynamic>>> getBatchProfitabilityReport() {
    return _getMapList('/reports/loteId-profitability/');
  }

  Future<List<Map<String, dynamic>>> getOrdersStatusReport() {
    return _getMapList('/reports/orders-estado/');
  }

  Future<List<Map<String, dynamic>>> _getMapList(String endpoint) async {
    final response = await _apiClient.get(endpoint);
    final list = _extractList(response);
    return list
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  List<dynamic> _extractList(dynamic response) {
    if (response is List) return response;
    if (response is Map && response['results'] is List) {
      return response['results'] as List;
    }
    return const [];
  }

  String _withQuery(String path, Map<String, String> queryParameters) {
    if (queryParameters.isEmpty) return path;
    final uri = Uri(path: path, queryParameters: queryParameters);
    return uri.toString();
  }
}


