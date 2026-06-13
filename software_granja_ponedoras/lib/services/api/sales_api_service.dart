import '../../models/sale.dart';
import '../../models/sale_detail.dart';
import 'api_client.dart';

class SalesApiService {
  const SalesApiService(this._apiClient);

  final ApiClient _apiClient;

  Future<List<Sale>> getSales({String? search, String? ordering}) async {
    final queryParameters = <String, String>{};
    if (search != null && search.trim().isNotEmpty) {
      queryParameters['search'] = search.trim();
    }
    if (ordering != null && ordering.trim().isNotEmpty) {
      queryParameters['ordering'] = ordering.trim();
    }

    final endpoint = _withQuery('/sales/', queryParameters);
    final response = await _apiClient.get(endpoint);
    final items = _extractList(response);

    return items
        .whereType<Map>()
        .map((item) => Sale.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<Sale> createSale({
    required int clienteId,
    int? pedidoId,
    DateTime? fecha,
    DateTime? date,
    required String metodoPago,
    String? origen,
    String? origin,
    required List<SaleDetail> detalles,
  }) async {
    final resolvedFecha = fecha ?? date ?? DateTime.now();
    final resolvedOrigen = origen ?? origin ?? 'DIRECT';
    final body = <String, dynamic>{
      'cliente_id': clienteId,
      'fecha': _toDateOnly(resolvedFecha),
      'metodo_pago': metodoPago.toUpperCase(),
      'origen': resolvedOrigen.toUpperCase(),
      'detalles': detalles.map((item) => item.toRequestJson()).toList(),
    };
    if (pedidoId != null) {
      body['pedido_id'] = pedidoId;
    }

    final response = await _apiClient.post('/sales/', body: body);
    if (response is! Map) {
      throw const ApiException('Respuesta inválida del servidor');
    }
    return Sale.fromJson(Map<String, dynamic>.from(response));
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



