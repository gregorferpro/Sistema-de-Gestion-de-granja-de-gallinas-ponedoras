import '../../models/egg_inventory.dart';
import '../../models/egg_movement.dart';
import '../../models/equipment.dart';
import '../../models/supply.dart';
import '../../models/supply_movement.dart';
import 'api_client.dart';

class InventoryApiService {
  const InventoryApiService(this._apiClient);

  final ApiClient _apiClient;

  Future<List<EggInventory>> getEggInventory() async {
    final response = await _apiClient.get('/inventory/egg-inventory/');
    final items = _extractList(response);

    return items
        .map(
          (item) =>
              EggInventory.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList();
  }

  Future<List<EggInventory>> getPublicCatalog() async {
    final response = await _apiClient.get('/public/catalog/');
    final items = _extractList(response);

    return items
        .map(
          (item) =>
              EggInventory.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList();
  }

  Future<List<EggInventory>> getEggPrices() async {
    final response = await _apiClient.get('/inventory/egg-prices/');
    final items = _extractList(response);

    return items
        .map(
          (item) =>
              EggInventory.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList();
  }

  Future<EggInventory> updateEggInventoryPrice({
    required int id,
    required double precioPorMaple,
    double? precioPorPaquete,
    bool autoCalculatePackage = false,
    bool? activo,
    String? description,
  }) async {
    final body = <String, dynamic>{'precio_por_maple': precioPorMaple};
    if (autoCalculatePackage) {
      body['precio_por_paquete'] = null;
    } else if (precioPorPaquete != null && precioPorPaquete > 0) {
      body['precio_por_paquete'] = precioPorPaquete;
    }
    if (activo != null) {
      body['activo'] = activo;
    }
    if (description != null) {
      body['descripcion'] = description;
    }

    final response = await _apiClient.patch(
      '/inventory/egg-prices/$id/',
      body: body,
    );
    return EggInventory.fromJson(Map<String, dynamic>.from(response as Map));
  }

  Future<List<EggMovement>> getEggMovements({String? search}) async {
    final queryParameters = <String, String>{};
    if (search != null && search.trim().isNotEmpty) {
      queryParameters['search'] = search.trim();
    }

    final endpoint = _withQuery('/inventory/egg-movements/', queryParameters);
    final response = await _apiClient.get(endpoint);
    final items = _extractList(response);

    return items
        .map(
          (item) =>
              EggMovement.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList();
  }

  Future<EggMovement> createEggMovement(EggMovement movement) async {
    final response = await _apiClient.post(
      '/inventory/egg-movements/',
      body: movement.toRequestJson(),
    );

    return EggMovement.fromJson(Map<String, dynamic>.from(response as Map));
  }

  Future<List<Supply>> getSupplies({String? search}) async {
    final queryParameters = <String, String>{};
    if (search != null && search.trim().isNotEmpty) {
      queryParameters['search'] = search.trim();
    }

    final endpoint = _withQuery('/inventory/supplies/', queryParameters);
    final response = await _apiClient.get(endpoint);
    final items = _extractList(response);

    return items
        .map((item) => Supply.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  Future<Supply> createSupply(Supply supply) async {
    final response = await _apiClient.post(
      '/inventory/supplies/',
      body: supply.toRequestJson(),
    );

    return Supply.fromJson(Map<String, dynamic>.from(response as Map));
  }

  Future<Supply> updateSupply(Supply supply) async {
    final response = await _apiClient.put(
      '/inventory/supplies/${supply.id}/',
      body: supply.toRequestJson(),
    );

    return Supply.fromJson(Map<String, dynamic>.from(response as Map));
  }

  Future<void> deleteSupply(int id) async {
    await _apiClient.delete('/inventory/supplies/$id/');
  }

  Future<List<SupplyMovement>> getSupplyMovements({int? supplyId}) async {
    final queryParameters = <String, String>{};
    if (supplyId != null) {
      queryParameters['insumo_id'] = supplyId.toString();
    }

    final endpoint = _withQuery(
      '/inventory/supply-movements/',
      queryParameters,
    );
    final response = await _apiClient.get(endpoint);
    final items = _extractList(response);

    return items
        .map(
          (item) =>
              SupplyMovement.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList();
  }

  Future<SupplyMovement> createSupplyMovement(SupplyMovement movement) async {
    final response = await _apiClient.post(
      '/inventory/supply-movements/',
      body: movement.toRequestJson(),
    );

    return SupplyMovement.fromJson(Map<String, dynamic>.from(response as Map));
  }

  Future<SupplyMovement> updateSupplyMovement(SupplyMovement movement) async {
    final response = await _apiClient.put(
      '/inventory/supply-movements/${movement.id}/',
      body: movement.toRequestJson(),
    );

    return SupplyMovement.fromJson(Map<String, dynamic>.from(response as Map));
  }

  Future<void> deleteSupplyMovement(int id) async {
    await _apiClient.delete('/inventory/supply-movements/$id/');
  }

  Future<List<Equipment>> getEquipment({String? search}) async {
    final queryParameters = <String, String>{};
    if (search != null && search.trim().isNotEmpty) {
      queryParameters['search'] = search.trim();
    }

    final endpoint = _withQuery('/inventory/equipment/', queryParameters);
    final response = await _apiClient.get(endpoint);
    final items = _extractList(response);

    return items
        .map(
          (item) => Equipment.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList();
  }

  Future<Equipment> createEquipment(Equipment equipment) async {
    final response = await _apiClient.post(
      '/inventory/equipment/',
      body: equipment.toRequestJson(),
    );

    return Equipment.fromJson(Map<String, dynamic>.from(response as Map));
  }

  Future<Equipment> updateEquipment(Equipment equipment) async {
    final response = await _apiClient.put(
      '/inventory/equipment/${equipment.id}/',
      body: equipment.toRequestJson(),
    );

    return Equipment.fromJson(Map<String, dynamic>.from(response as Map));
  }

  Future<void> deleteEquipment(int id) async {
    await _apiClient.delete('/inventory/equipment/$id/');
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

