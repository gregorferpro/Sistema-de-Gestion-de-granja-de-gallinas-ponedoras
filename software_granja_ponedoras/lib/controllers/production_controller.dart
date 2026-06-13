import 'package:flutter/foundation.dart';

import '../models/daily_production.dart';
import '../models/flock_batch.dart';
import '../models/production_detail.dart';
import '../services/api/api_client.dart';
import '../services/api/batches_api_service.dart';
import '../services/api/production_api_service.dart';

class ProductionController extends ChangeNotifier {
  ProductionController(this._productionApiService, this._batchesApiService);

  final ProductionApiService _productionApiService;
  final BatchesApiService _batchesApiService;

  List<DailyProduction> _productions = const [];
  List<ProductionDetail> _productionDetails = const [];
  List<FlockBatch> _activeBatches = const [];
  bool _isLoading = false;
  bool _isSaving = false;
  String? _errorMessage;

  List<DailyProduction> get productions => _productions;
  List<ProductionDetail> get productionDetails => _productionDetails;
  List<FlockBatch> get activeBatches => _activeBatches;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;

  Future<void> loadInitialData() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final batchesFuture = _batchesApiService.getBatches(estado: 'ACTIVE');
      final productionsFuture = _productionApiService.getProductions();
      final results = await Future.wait([batchesFuture, productionsFuture]);
      _activeBatches = results[0] as List<FlockBatch>;
      _productions = results[1] as List<DailyProduction>;
      _productionDetails = _extractDetails(_productions);
    } on ApiException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'No se pudo cargar la producción';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refresh() {
    return loadInitialData();
  }

  Future<bool> createProduction({
    required int loteId,
    required DateTime date,
    required String observation,
    required String categoriaHuevo,
    required int quantity,
  }) async {
    final production = DailyProduction(
      id: 0,
      loteId: loteId,
      loteCodigo: '',
      date: date,
      stockAnterior: 0,
      stockActual: 0,
      totalQuantity: quantity,
      observation: observation.trim(),
      detalles: [
        ProductionDetail(
          id: 0,
          production: 0,
          categoriaHuevo: categoriaHuevo.trim().toUpperCase(),
          quantity: quantity,
        ),
      ],
    );

    return _saveProduction(production, isUpdate: false);
  }

  Future<bool> updateProduction(DailyProduction production) {
    return _saveProduction(production, isUpdate: true);
  }

  Future<bool> deleteProduction(int id) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _productionApiService.deleteProduction(id);
      _productions = _productions.where((item) => item.id != id).toList();
      _productionDetails = _extractDetails(_productions);
      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return false;
    } catch (_) {
      _errorMessage = 'No se pudo eliminar la producción';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> createDetail({
    required int productionId,
    required String categoriaHuevo,
    required int quantity,
  }) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _productionApiService.createProductionDetail(
        ProductionDetail(
          id: 0,
          production: productionId,
          categoriaHuevo: categoriaHuevo.trim().toUpperCase(),
          quantity: quantity,
        ),
      );
      await _reloadProductionsAndDetails();
      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return false;
    } catch (_) {
      _errorMessage = 'No se pudo registrar el detalle de producción';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> updateDetail(ProductionDetail detail) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _productionApiService.updateProductionDetail(detail);
      await _reloadProductionsAndDetails();
      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return false;
    } catch (_) {
      _errorMessage = 'No se pudo actualizar el detalle de producción';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> deleteDetail(int id) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _productionApiService.deleteProductionDetail(id);
      await _reloadProductionsAndDetails();
      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return false;
    } catch (_) {
      _errorMessage = 'No se pudo eliminar el detalle de producción';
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

  Future<bool> _saveProduction(
    DailyProduction production, {
    required bool isUpdate,
  }) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final savedProduction = isUpdate
          ? await _productionApiService.updateProduction(production)
          : await _productionApiService.createProduction(production);

      if (isUpdate) {
        _productions = _productions
            .map(
              (current) => current.id == savedProduction.id
                  ? savedProduction
                  : current,
            )
            .toList();
      } else {
        _productions = [savedProduction, ..._productions];
      }

      _productionDetails = _extractDetails(_productions);
      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return false;
    } catch (_) {
      _errorMessage = isUpdate
          ? 'No se pudo actualizar la producción'
          : 'No se pudo registrar la producción';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<void> _reloadProductionsAndDetails() async {
    _productions = await _productionApiService.getProductions();
    _productionDetails = _extractDetails(_productions);
  }

  List<ProductionDetail> _extractDetails(List<DailyProduction> productions) {
    return productions.expand((production) => production.detalles).toList();
  }
}

