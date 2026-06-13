import '../../models/flock_monitoring.dart';
import '../../models/flock_risk_prediction.dart';
import '../../models/health_event.dart';
import 'api_client.dart';

class MonitoringApiService {
  const MonitoringApiService(this._apiClient);

  final ApiClient _apiClient;

  Future<List<FlockMonitoring>> getMonitoring({String? search}) async {
    final queryParameters = <String, String>{};
    if (search != null && search.trim().isNotEmpty) {
      queryParameters['search'] = search.trim();
    }

    final endpoint = _withQuery('/monitoring/', queryParameters);
    final response = await _apiClient.get(endpoint);
    final data = _extractList(response);

    return data
        .map(
          (item) =>
              FlockMonitoring.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList();
  }

  Future<FlockMonitoring> createMonitoring(FlockMonitoring monitoring) async {
    final response = await _apiClient.post(
      '/monitoring/',
      body: monitoring.toRequestJson(),
    );

    return FlockMonitoring.fromJson(Map<String, dynamic>.from(response as Map));
  }

  Future<FlockMonitoring> updateMonitoring(FlockMonitoring monitoring) async {
    final response = await _apiClient.put(
      '/monitoring/${monitoring.id}/',
      body: monitoring.toRequestJson(),
    );

    return FlockMonitoring.fromJson(Map<String, dynamic>.from(response as Map));
  }

  Future<void> deleteMonitoring(int id) async {
    await _apiClient.delete('/monitoring/$id/');
  }

  Future<List<HealthEvent>> getHealthEvents({String? search}) async {
    final queryParameters = <String, String>{};
    if (search != null && search.trim().isNotEmpty) {
      queryParameters['search'] = search.trim();
    }

    final endpoint = _withQuery('/health-events/', queryParameters);
    final response = await _apiClient.get(endpoint);
    final data = _extractList(response);

    return data
        .map(
          (item) =>
              HealthEvent.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList();
  }

  Future<HealthEvent> createHealthEvent(HealthEvent event) async {
    final response = await _apiClient.post(
      '/health-events/',
      body: event.toRequestJson(),
    );

    return HealthEvent.fromJson(Map<String, dynamic>.from(response as Map));
  }

  Future<HealthEvent> updateHealthEvent(HealthEvent event) async {
    final response = await _apiClient.put(
      '/health-events/${event.id}/',
      body: event.toRequestJson(),
    );

    return HealthEvent.fromJson(Map<String, dynamic>.from(response as Map));
  }

  Future<void> deleteHealthEvent(int id) async {
    await _apiClient.delete('/health-events/$id/');
  }

  Future<FlockRiskPrediction> getFlockRisk(int loteId) async {
    final response = await _apiClient.get('/flocks/$loteId/risk/');
    return FlockRiskPrediction.fromJson(
      Map<String, dynamic>.from(response as Map),
    );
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

