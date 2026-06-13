import 'package:flutter/foundation.dart';

import '../models/flock_batch.dart';
import '../services/api/api_client.dart';
import '../services/api/batches_api_service.dart';

class BatchesController extends ChangeNotifier {
  BatchesController(this._batchesApiService);

  final BatchesApiService _batchesApiService;

  List<FlockBatch> _batches = const [];
  bool _isLoading = false;
  bool _isSaving = false;
  String? _errorMessage;

  String _search = '';
  String _stageFilter = '';
  String _statusFilter = '';

  List<FlockBatch> get batches => _batches;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;
  String get search => _search;
  String get stageFilter => _stageFilter;
  String get statusFilter => _statusFilter;

  Future<void> loadBatches({
    String search = '',
    String stage = '',
    String estado = '',
  }) async {
    _search = search;
    _stageFilter = stage;
    _statusFilter = estado;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _batches = await _batchesApiService.getBatches(
        search: _search,
        stage: _stageFilter,
        estado: _statusFilter,
      );
    } on ApiException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'No se pudieron cargar los lotes';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refresh() {
    return loadBatches(
      search: _search,
      stage: _stageFilter,
      estado: _statusFilter,
    );
  }

  Future<bool> createBatch({
    required String codigo,
    required DateTime fechaInicio,
    DateTime? fechaFin,
    required int cantidadInicial,
    required int cantidadActual,
    required String stage,
    required String estado,
  }) async {
    final loteId = FlockBatch(
      id: 0,
      codigo: codigo.trim(),
      fechaInicio: fechaInicio,
      fechaFin: fechaFin,
      cantidadInicial: cantidadInicial,
      cantidadActual: cantidadActual,
      stage: stage.trim().toUpperCase(),
      estado: estado.trim().toUpperCase(),
      mortalidad: cantidadInicial > cantidadActual
          ? cantidadInicial - cantidadActual
          : 0,
    );

    return _saveBatch(loteId, isUpdate: false);
  }

  Future<bool> updateBatch(FlockBatch loteId) {
    return _saveBatch(loteId, isUpdate: true);
  }

  Future<bool> deleteBatch(int id) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _batchesApiService.deleteBatch(id);
      _batches = _batches.where((loteId) => loteId.id != id).toList();
      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return false;
    } catch (_) {
      _errorMessage = 'No se pudo eliminar el lote';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  void clearFilters() {
    _search = '';
    _stageFilter = '';
    _statusFilter = '';
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  Future<bool> _saveBatch(FlockBatch loteId, {required bool isUpdate}) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final savedBatch = isUpdate
          ? await _batchesApiService.updateBatch(loteId)
          : await _batchesApiService.createBatch(loteId);

      if (isUpdate) {
        _batches = _batches
            .map(
              (current) => current.id == savedBatch.id ? savedBatch : current,
            )
            .toList();
      } else {
        _batches = [savedBatch, ..._batches];
      }

      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return false;
    } catch (_) {
      _errorMessage = isUpdate
          ? 'No se pudo actualizar el lote'
          : 'No se pudo registrar el lote';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }
}

