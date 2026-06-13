import '../../models/order.dart';
import '../../models/cart_item.dart';
import 'api_client.dart';

class OrdersApiService {
  const OrdersApiService(this._apiClient);

  final ApiClient _apiClient;

  Future<List<Order>> getOrders({
    String? search,
    String? estado,
    String? ordering,
  }) async {
    final queryParameters = <String, String>{};
    if (search != null && search.trim().isNotEmpty) {
      queryParameters['search'] = search.trim();
    }
    if (estado != null && estado.trim().isNotEmpty) {
      queryParameters['estado'] = estado.trim().toUpperCase();
    }
    if (ordering != null && ordering.trim().isNotEmpty) {
      queryParameters['ordering'] = ordering.trim();
    }

    final endpoint = _withQuery('/orders/', queryParameters);
    final response = await _apiClient.get(endpoint);
    final items = _extractList(response);
    return items
        .whereType<Map>()
        .map((item) => Order.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<Order> createClientOrder({
    required String categoriaHuevo,
    int? cantidad,
    int? quantity,
    required double precioUnitario,
    String tipoUnidad = 'MAPLE',
    required String metodoPago,
    required String fechaEntrega,
    required String horaEntrega,
    String? direccionEntrega,
    String? deliveryAddress,
    String? referenciaEntrega,
    String? deliveryReference,
    double? latitud,
    double? latitude,
    double? longitud,
    double? longitude,
    String? observacion,
    String? observation,
    int? ubicacionEntregaId,
  }) async {
    final resolvedCantidad = cantidad ?? quantity ?? 0;
    final resolvedDireccion = direccionEntrega ?? deliveryAddress ?? '';
    final resolvedReferencia = referenciaEntrega ?? deliveryReference ?? '';
    final resolvedLatitud = latitud ?? latitude;
    final resolvedLongitud = longitud ?? longitude;
    final resolvedObservacion = observacion ?? observation ?? '';

    final detallesPayload = [
      {
        'categoria_huevo': categoriaHuevo,
        'tipo_unidad': tipoUnidad,
        'cantidad': resolvedCantidad,
        'precio_unitario': precioUnitario,
      },
    ];

    final body = _buildOrderRequestBody(
      metodoPago: metodoPago,
      fechaEntrega: fechaEntrega,
      horaEntrega: horaEntrega,
      observacion: resolvedObservacion,
      ubicacionEntregaId: ubicacionEntregaId,
      direccion: resolvedDireccion,
      referencia: resolvedReferencia,
      latitud: resolvedLatitud,
      longitud: resolvedLongitud,
      detallesPayload: detallesPayload,
    );

    final response = await _apiClient.post('/orders/', body: body);
    if (response is! Map) {
      throw const ApiException('Respuesta inválida del servidor');
    }
    return Order.fromJson(Map<String, dynamic>.from(response));
  }

  Future<Order> createClientOrderFromCart({
    required List<CartItem> items,
    required String metodoPago,
    required String fechaEntrega,
    required String horaEntrega,
    String? direccionEntrega,
    String? deliveryAddress,
    String? referenciaEntrega,
    String? deliveryReference,
    double? latitud,
    double? latitude,
    double? longitud,
    double? longitude,
    String? observacion,
    String? observation,
    int? ubicacionEntregaId,
  }) async {
    final resolvedDireccion = direccionEntrega ?? deliveryAddress ?? '';
    final resolvedReferencia = referenciaEntrega ?? deliveryReference ?? '';
    final resolvedLatitud = latitud ?? latitude;
    final resolvedLongitud = longitud ?? longitude;
    final resolvedObservacion = observacion ?? observation ?? '';

    final detallesPayload = items
        .map(
          (item) => {
            'categoria_huevo': item.categoria.trim().toUpperCase(),
            'tipo_unidad': item.tipoUnidad,
            'cantidad': item.cantidad,
            'precio_unitario': item.precioUnitario,
          },
        )
        .toList();

    final body = _buildOrderRequestBody(
      metodoPago: metodoPago,
      fechaEntrega: fechaEntrega,
      horaEntrega: horaEntrega,
      observacion: resolvedObservacion,
      ubicacionEntregaId: ubicacionEntregaId,
      direccion: resolvedDireccion,
      referencia: resolvedReferencia,
      latitud: resolvedLatitud,
      longitud: resolvedLongitud,
      detallesPayload: detallesPayload,
    );

    final response = await _apiClient.post('/orders/', body: body);
    if (response is! Map) {
      throw const ApiException('Respuesta inválida del servidor');
    }
    return Order.fromJson(Map<String, dynamic>.from(response));
  }

  Future<Order> updateOrderStatus({
    required int pedidoId,
    required String action,
    Map<String, dynamic>? body,
  }) async {
    final normalizedAction = action.trim().toLowerCase();
    final response = await _apiClient.post(
      '/orders/$pedidoId/$normalizedAction/',
      body: body,
    );
    if (response is! Map) {
      throw const ApiException('Respuesta inválida del servidor');
    }
    return Order.fromJson(Map<String, dynamic>.from(response));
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

  Map<String, dynamic> _buildOrderRequestBody({
    required String metodoPago,
    required String fechaEntrega,
    required String horaEntrega,
    required String observacion,
    required int? ubicacionEntregaId,
    required String direccion,
    required String referencia,
    required double? latitud,
    required double? longitud,
    required List<Map<String, dynamic>> detallesPayload,
  }) {
    final body = <String, dynamic>{
      'fecha_entrega': fechaEntrega,
      'hora_entrega': horaEntrega,
      'metodo_pago': metodoPago,
      'observacion': observacion,
      'detalles': detallesPayload,
      'detalle_pedido': detallesPayload,
    };

    if (ubicacionEntregaId != null) {
      body['ubicacion_entrega_id'] = ubicacionEntregaId;
    } else {
      body['ubicacion_entrega'] = {
        'direccion': direccion,
        'referencia': referencia,
        'latitud': latitud,
        'longitud': longitud,
      };
    }

    return body;
  }
}
