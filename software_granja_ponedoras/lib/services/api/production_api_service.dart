import '../../models/daily_production.dart';
import '../../models/production_detail.dart';
import 'api_client.dart';

class ProductionApiService {
  const ProductionApiService(this._apiClient);

  final ApiClient _apiClient;

  Future<List<DailyProduction>> getProductions({String? search}) async {
    final queryParameters = <String, String>{};
    if (search != null && search.trim().isNotEmpty) {
      queryParameters['search'] = search.trim();
    }

    final endpoint = _withQuery('/production/', queryParameters);
    final response = await _apiClient.get(endpoint);
    final data = _extractList(response);

    return data
        .map(
          (item) => DailyProduction.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList();
  }

  Future<DailyProduction> createProduction(DailyProduction production) async {
    final response = await _apiClient.post(
      '/production/',
      body: production.toRequestJson(),
    );

    return DailyProduction.fromJson(Map<String, dynamic>.from(response as Map));
  }

  Future<DailyProduction> updateProduction(DailyProduction production) async {
    final response = await _apiClient.put(
      '/production/${production.id}/',
      body: {
        'lote_id': production.loteId,
        'fecha': _toDateOnly(production.date),
        'observacion': production.observation,
      },
    );

    return DailyProduction.fromJson(Map<String, dynamic>.from(response as Map));
  }

  Future<void> deleteProduction(int id) async {
    await _apiClient.delete('/production/$id/');
  }

  Future<List<ProductionDetail>> getProductionDetails({
    int? productionId,
    String? categoria,
  }) async {
    final queryParameters = <String, String>{};
    if (productionId != null) {
      queryParameters['produccion_id'] = productionId.toString();
    }
    if (categoria != null && categoria.trim().isNotEmpty) {
      queryParameters['categoria_huevo'] = categoria.trim().toUpperCase();
    }

    final endpoint = _withQuery('/production/detalles/', queryParameters);
    final response = await _apiClient.get(endpoint);
    final data = _extractList(response);

    return data
        .map(
          (item) => ProductionDetail.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
        )
        .toList();
  }

  Future<ProductionDetail> createProductionDetail(ProductionDetail detail) async {
    final response = await _apiClient.post(
      '/production/detalles/',
      body: detail.toRequestJson(),
    );

    return ProductionDetail.fromJson(Map<String, dynamic>.from(response as Map));
  }

  Future<ProductionDetail> updateProductionDetail(ProductionDetail detail) async {
    final response = await _apiClient.put(
      '/production/detalles/${detail.id}/',
      body: detail.toRequestJson(),
    );

    return ProductionDetail.fromJson(Map<String, dynamic>.from(response as Map));
  }

  Future<void> deleteProductionDetail(int id) async {
    await _apiClient.delete('/production/detalles/$id/');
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

  String _toDateOnly(DateTime value) {
    final mes = value.month.toString().padLeft(2, '0');
    final day = value.day.toString().padLeft(2, '0');
    return '${value.year}-$mes-$day';
  }
}


