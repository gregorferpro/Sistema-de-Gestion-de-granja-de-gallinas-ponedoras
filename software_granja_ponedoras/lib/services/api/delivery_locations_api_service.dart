import '../../models/delivery_location.dart';
import 'api_client.dart';

class DeliveryLocationsApiService {
  const DeliveryLocationsApiService(this._apiClient);

  final ApiClient _apiClient;

  Future<List<DeliveryLocation>> getMyLocations() async {
    final response = await _apiClient.get('/orders/delivery-locations/');
    final items = _extractList(response);
    return items
        .whereType<Map>()
        .map((item) => DeliveryLocation.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<DeliveryLocation> createLocation({
    required String direccion,
    String referencia = '',
    double? latitud,
    double? longitud,
  }) async {
    final response = await _apiClient.post(
      '/orders/delivery-locations/',
      body: {
        'direccion': direccion.trim(),
        'referencia': referencia.trim(),
        'latitud': latitud,
        'longitud': longitud,
      },
    );
    if (response is! Map) {
      throw const ApiException('Respuesta inválida del servidor');
    }
    return DeliveryLocation.fromJson(Map<String, dynamic>.from(response));
  }

  List<dynamic> _extractList(dynamic response) {
    if (response is List) return response;
    if (response is Map && response['results'] is List) {
      return response['results'] as List;
    }
    return const [];
  }
}
