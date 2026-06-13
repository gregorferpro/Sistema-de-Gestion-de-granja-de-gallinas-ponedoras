import 'package:flutter/foundation.dart';

import '../models/egg_inventory.dart';
import '../models/egg_movement.dart';
import '../models/equipment.dart';
import '../models/supply.dart';
import '../models/supply_movement.dart';
import '../services/api/api_client.dart';
import '../services/api/inventory_api_service.dart';

class InventoryController extends ChangeNotifier {
  InventoryController(this._inventoryApiService);

  final InventoryApiService _inventoryApiService;

  List<EggInventory> _eggInventory = const [];
  List<EggMovement> _eggMovements = const [];
  List<Supply> _supplies = const [];
  List<SupplyMovement> _supplyMovements = const [];
  List<Equipment> _equipment = const [];
  bool _isLoading = false;
  bool _isSaving = false;
  String? _errorMessage;

  List<EggInventory> get eggInventory => _eggInventory;
  List<EggMovement> get eggMovements => _eggMovements;
  List<Supply> get supplies => _supplies;
  List<SupplyMovement> get supplyMovements => _supplyMovements;
  List<Equipment> get equipment => _equipment;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;

  List<EggInventory> get lowStockEggInventory {
    return _eggInventory.where((item) => item.stockBajo).toList();
  }

  List<Supply> get lowStockSupplies {
    return _supplies.where((item) => item.stockBajo).toList();
  }

  Future<void> loadInitialData() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _inventoryApiService.getEggPrices(),
        _inventoryApiService.getEggMovements(),
        _inventoryApiService.getSupplies(),
        _inventoryApiService.getSupplyMovements(),
        _inventoryApiService.getEquipment(),
      ]);

      _eggInventory = results[0] as List<EggInventory>;
      _eggMovements = results[1] as List<EggMovement>;
      _supplies = _sortSupplies(results[2] as List<Supply>);
      _supplyMovements = results[3] as List<SupplyMovement>;
      _equipment = _sortEquipment(results[4] as List<Equipment>);
    } on ApiException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'No se pudo cargar el inventario';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refresh() {
    return loadInitialData();
  }

  Future<bool> createEggMovement(EggMovement movement) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final created = await _inventoryApiService.createEggMovement(movement);
      _eggMovements = [created, ..._eggMovements];
      _eggInventory = await _inventoryApiService.getEggPrices();
      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return false;
    } catch (_) {
      _errorMessage = 'No se pudo registrar el movimiento de huevos';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> updateEggInventoryPrice({
    required int inventoryId,
    required double precioPorMaple,
    double? precioPorPaquete,
    bool autoCalculatePackage = false,
    bool? activo,
    String? description,
  }) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final updated = await _inventoryApiService.updateEggInventoryPrice(
        id: inventoryId,
        precioPorMaple: precioPorMaple,
        precioPorPaquete: precioPorPaquete,
        autoCalculatePackage: autoCalculatePackage,
        activo: activo,
        description: description,
      );
      _eggInventory = _eggInventory
          .map((item) => item.id == updated.id ? updated : item)
          .toList();
      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return false;
    } catch (_) {
      _errorMessage = 'No se pudo actualizar la configuracion de precios';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> createSupply(Supply supply) {
    return _saveSupply(supply, isUpdate: false);
  }

  Future<bool> updateSupply(Supply supply) {
    return _saveSupply(supply, isUpdate: true);
  }

  Future<bool> deleteSupply(int id) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _inventoryApiService.deleteSupply(id);
      _supplies = _supplies.where((item) => item.id != id).toList();
      _supplyMovements = _supplyMovements
          .where((item) => item.supply != id)
          .toList();
      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return false;
    } catch (_) {
      _errorMessage = 'No se pudo eliminar el insumo';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> createSupplyMovement(SupplyMovement movement) {
    return _saveSupplyMovement(movement, isUpdate: false);
  }

  Future<bool> updateSupplyMovement(SupplyMovement movement) {
    return _saveSupplyMovement(movement, isUpdate: true);
  }

  Future<bool> deleteSupplyMovement(int id) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _inventoryApiService.deleteSupplyMovement(id);
      _supplyMovements = _supplyMovements
          .where((item) => item.id != id)
          .toList();
      _supplies = _sortSupplies(await _inventoryApiService.getSupplies());
      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return false;
    } catch (_) {
      _errorMessage = 'No se pudo eliminar el movimiento de insumo';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> createEquipment(Equipment equipment) {
    return _saveEquipment(equipment, isUpdate: false);
  }

  Future<bool> updateEquipment(Equipment equipment) {
    return _saveEquipment(equipment, isUpdate: true);
  }

  Future<bool> deleteEquipment(int id) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _inventoryApiService.deleteEquipment(id);
      _equipment = _equipment.where((item) => item.id != id).toList();
      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return false;
    } catch (_) {
      _errorMessage = 'No se pudo eliminar el equipo';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  Supply? findSupplyById(int id) {
    for (final supply in _supplies) {
      if (supply.id == id) return supply;
    }
    return null;
  }

  Future<bool> _saveSupply(Supply supply, {required bool isUpdate}) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final saved = isUpdate
          ? await _inventoryApiService.updateSupply(supply)
          : await _inventoryApiService.createSupply(supply);

      if (isUpdate) {
        _supplies = _supplies
            .map((item) => item.id == saved.id ? saved : item)
            .toList();
      } else {
        _supplies = [saved, ..._supplies];
      }

      _supplies = _sortSupplies(_supplies);
      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return false;
    } catch (_) {
      _errorMessage = isUpdate
          ? 'No se pudo actualizar el insumo'
          : 'No se pudo registrar el insumo';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> _saveSupplyMovement(
    SupplyMovement movement, {
    required bool isUpdate,
  }) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final saved = isUpdate
          ? await _inventoryApiService.updateSupplyMovement(movement)
          : await _inventoryApiService.createSupplyMovement(movement);

      if (isUpdate) {
        _supplyMovements = _supplyMovements
            .map((item) => item.id == saved.id ? saved : item)
            .toList();
      } else {
        _supplyMovements = [saved, ..._supplyMovements];
      }

      _supplies = _sortSupplies(await _inventoryApiService.getSupplies());
      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return false;
    } catch (_) {
      _errorMessage = isUpdate
          ? 'No se pudo actualizar el movimiento de insumo'
          : 'No se pudo registrar el movimiento de insumo';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> _saveEquipment(
    Equipment equipment, {
    required bool isUpdate,
  }) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final saved = isUpdate
          ? await _inventoryApiService.updateEquipment(equipment)
          : await _inventoryApiService.createEquipment(equipment);

      if (isUpdate) {
        _equipment = _equipment
            .map((item) => item.id == saved.id ? saved : item)
            .toList();
      } else {
        _equipment = [saved, ..._equipment];
      }

      _equipment = _sortEquipment(_equipment);
      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return false;
    } catch (_) {
      _errorMessage = isUpdate
          ? 'No se pudo actualizar el equipo'
          : 'No se pudo registrar el equipo';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  List<Supply> _sortSupplies(List<Supply> values) {
    final sorted = [...values];
    sorted.sort((a, b) => a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase()));
    return sorted;
  }

  List<Equipment> _sortEquipment(List<Equipment> values) {
    final sorted = [...values];
    sorted.sort((a, b) => a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase()));
    return sorted;
  }
}

