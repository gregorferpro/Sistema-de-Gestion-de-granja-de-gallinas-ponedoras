import '../../models/flock_batch.dart';
import 'api_client.dart';

class BatchesApiService {
  const BatchesApiService(this._apiClient);

  final ApiClient _apiClient;

  Future<List<FlockBatch>> getBatches({
    String? search,
    String? stage,
    String? estado,
  }) async {
    final queryParameters = <String, String>{};

    if (search != null && search.trim().isNotEmpty) {
      queryParameters['search'] = search.trim();
    }
    if (stage != null && stage.trim().isNotEmpty) {
      queryParameters['etapa'] = stage.trim().toUpperCase();
    }
    if (estado != null && estado.trim().isNotEmpty) {
      queryParameters['estado'] = estado.trim().toUpperCase();
    }

    final endpoint = _withQuery('/batches/', queryParameters);
    final response = await _apiClient.get(endpoint);
    final data = _extractList(response);

    return data
        .map(
          (item) => FlockBatch.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList();
  }

  Future<FlockBatch> createBatch(FlockBatch loteId) async {
    final response = await _apiClient.post(
      '/batches/',
      body: loteId.toRequestJson(),
    );

    return FlockBatch.fromJson(Map<String, dynamic>.from(response as Map));
  }

  Future<FlockBatch> updateBatch(FlockBatch loteId) async {
    final response = await _apiClient.put(
      '/batches/${loteId.id}/',
      body: loteId.toRequestJson(),
    );

    return FlockBatch.fromJson(Map<String, dynamic>.from(response as Map));
  }

  Future<FlockBatch> updateBatchStage({
    required int loteId,
    required String stage,
  }) async {
    final response = await _apiClient.post(
      '/batches/$loteId/update-stage/',
      body: {'etapa': stage.trim().toUpperCase()},
    );

    return FlockBatch.fromJson(Map<String, dynamic>.from(response as Map));
  }

  Future<void> deleteBatch(int id) async {
    await _apiClient.delete('/batches/$id/');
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

