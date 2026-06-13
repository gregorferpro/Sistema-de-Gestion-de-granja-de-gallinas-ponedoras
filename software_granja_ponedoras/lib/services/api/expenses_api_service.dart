import '../../models/expense.dart';
import 'api_client.dart';

class ExpensesApiService {
  const ExpensesApiService(this._apiClient);

  final ApiClient _apiClient;

  Future<List<Expense>> getExpenses({
    String? search,
    String? tipoEgreso,
    String? stage,
    int? loteId,
    int? mes,
    int? anio,
    String? ordering,
  }) async {
    final queryParameters = <String, String>{};

    if (search != null && search.trim().isNotEmpty) {
      queryParameters['search'] = search.trim();
    }
    if (tipoEgreso != null && tipoEgreso.trim().isNotEmpty) {
      queryParameters['tipo_egreso'] = tipoEgreso.trim().toUpperCase();
    }
    if (stage != null && stage.trim().isNotEmpty) {
      queryParameters['etapa'] = stage.trim().toUpperCase();
    }
    if (loteId != null) {
      queryParameters['lote_id'] = loteId.toString();
    }
    if (mes != null) {
      queryParameters['mes'] = mes.toString();
    }
    if (anio != null) {
      queryParameters['anio'] = anio.toString();
    }
    if (ordering != null && ordering.trim().isNotEmpty) {
      queryParameters['ordering'] = ordering.trim();
    }

    final endpoint = _withQuery('/expenses/', queryParameters);
    final response = await _apiClient.get(endpoint);
    final items = _extractList(response);

    return items
        .whereType<Map>()
        .map((item) => Expense.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<Expense> createExpense(Expense expense) async {
    final response = await _apiClient.post(
      '/expenses/',
      body: expense.toRequestJson(),
    );
    if (response is! Map) {
      throw const ApiException('Respuesta inválida del servidor');
    }
    return Expense.fromJson(Map<String, dynamic>.from(response));
  }

  Future<Expense> updateExpense(Expense expense) async {
    final response = await _apiClient.put(
      '/expenses/${expense.id}/',
      body: expense.toRequestJson(),
    );
    if (response is! Map) {
      throw const ApiException('Respuesta inválida del servidor');
    }
    return Expense.fromJson(Map<String, dynamic>.from(response));
  }

  Future<void> deleteExpense(int id) async {
    await _apiClient.delete('/expenses/$id/');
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


