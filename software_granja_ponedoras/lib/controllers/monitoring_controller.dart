import 'package:flutter/foundation.dart';

import '../models/flock_batch.dart';
import '../models/flock_monitoring.dart';
import '../models/flock_risk_prediction.dart';
import '../models/health_event.dart';
import '../services/api/api_client.dart';
import '../services/api/batches_api_service.dart';
import '../services/api/monitoring_api_service.dart';

class MonitoringController extends ChangeNotifier {
  MonitoringController(this._monitoringApiService, this._batchesApiService);

  final MonitoringApiService _monitoringApiService;
  final BatchesApiService _batchesApiService;

  List<FlockMonitoring> _monitoringRecords = const [];
  List<HealthEvent> _healthEvents = const [];
  List<FlockBatch> _activeBatches = const [];
  FlockRiskPrediction? _selectedBatchRisk;
  int? _selectedBatchRiskBatchId;
  bool _isLoading = false;
  bool _isSaving = false;
  bool _isRiskLoading = false;
  String? _errorMessage;
  String? _riskErrorMessage;

  List<FlockMonitoring> get monitoringRecords => _monitoringRecords;
  List<HealthEvent> get healthEvents => _healthEvents;
  List<FlockBatch> get activeBatches => _activeBatches;
  FlockRiskPrediction? get selectedBatchRisk => _selectedBatchRisk;
  int? get selectedBatchRiskBatchId => _selectedBatchRiskBatchId;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  bool get isRiskLoading => _isRiskLoading;
  String? get errorMessage => _errorMessage;
  String? get riskErrorMessage => _riskErrorMessage;

  Future<void> loadInitialData() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final batchesFuture = _batchesApiService.getBatches(estado: 'ACTIVE');
      final monitoringFuture = _monitoringApiService.getMonitoring();
      final eventsFuture = _monitoringApiService.getHealthEvents();
      final results = await Future.wait([
        batchesFuture,
        monitoringFuture,
        eventsFuture,
      ]);

      _activeBatches = results[0] as List<FlockBatch>;
      _monitoringRecords = _collapseMonitoringRows(
        results[1] as List<FlockMonitoring>,
      );
      _healthEvents = results[2] as List<HealthEvent>;

      if (_activeBatches.isNotEmpty) {
        final loteId = _activeBatches.first.id;
        _selectedBatchRiskBatchId = loteId;
        try {
          _selectedBatchRisk = await _monitoringApiService.getFlockRisk(
            loteId,
          );
          _riskErrorMessage = null;
        } on ApiException catch (error) {
          _riskErrorMessage = error.message;
          _selectedBatchRisk = null;
        } catch (_) {
          _riskErrorMessage = 'No se pudo cargar la prediccion del lote';
          _selectedBatchRisk = null;
        }
      } else {
        _selectedBatchRiskBatchId = null;
        _selectedBatchRisk = null;
        _riskErrorMessage = null;
      }
    } on ApiException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'No se pudo cargar el monitoreo';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refresh() {
    return loadInitialData();
  }

  Future<bool> createMonitoring(FlockMonitoring monitoring) async {
    return _saveMonitoring(monitoring, isUpdate: false);
  }

  Future<bool> updateMonitoring(FlockMonitoring monitoring) async {
    return _saveMonitoring(monitoring, isUpdate: true);
  }

  Future<bool> deleteMonitoring(int id) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _monitoringApiService.deleteMonitoring(id);
      await loadInitialData();
      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return false;
    } catch (_) {
      _errorMessage = 'No se pudo eliminar el monitoreo';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> createHealthEvent(HealthEvent event) async {
    return _saveHealthEvent(event, isUpdate: false);
  }

  Future<bool> updateHealthEvent(HealthEvent event) async {
    return _saveHealthEvent(event, isUpdate: true);
  }

  Future<bool> deleteHealthEvent(int id) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _monitoringApiService.deleteHealthEvent(id);
      _healthEvents = _healthEvents.where((item) => item.id != id).toList();
      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return false;
    } catch (_) {
      _errorMessage = 'No se pudo eliminar el evento sanitario';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> updateBatchStage({
    required int loteId,
    required String stage,
  }) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final updated = await _batchesApiService.updateBatchStage(
        loteId: loteId,
        stage: stage,
      );

      _activeBatches = _activeBatches
          .map((loteId) => loteId.id == updated.id ? updated : loteId)
          .toList();
      _monitoringRecords = _monitoringRecords
          .map(
            (record) => record.loteId == updated.id
                ? record.copyWith(loteEtapa: updated.stage)
                : record,
          )
          .toList();
      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return false;
    } catch (_) {
      _errorMessage = 'No se pudo actualizar la etapa del lote';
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

  Future<void> loadBatchRisk(int loteId) async {
    _isRiskLoading = true;
    _riskErrorMessage = null;
    _selectedBatchRiskBatchId = loteId;
    notifyListeners();

    try {
      _selectedBatchRisk = await _monitoringApiService.getFlockRisk(loteId);
    } on ApiException catch (error) {
      _riskErrorMessage = error.message;
      _selectedBatchRisk = null;
    } catch (_) {
      _riskErrorMessage = 'No se pudo cargar la prediccion del lote';
      _selectedBatchRisk = null;
    } finally {
      _isRiskLoading = false;
      notifyListeners();
    }
  }

  Future<bool> _saveMonitoring(
    FlockMonitoring monitoring, {
    required bool isUpdate,
  }) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final saved = isUpdate
          ? await _monitoringApiService.updateMonitoring(monitoring)
          : await _monitoringApiService.createMonitoring(monitoring);

      if (isUpdate) {
        _monitoringRecords = _monitoringRecords
            .map((item) => item.id == saved.id ? saved : item)
            .toList();
      } else {
        _monitoringRecords = [saved, ..._monitoringRecords];
      }
      _monitoringRecords = _collapseMonitoringRows(_monitoringRecords);
      _selectedBatchRiskBatchId = saved.loteId;
      await loadBatchRisk(saved.loteId);
      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return false;
    } catch (_) {
      _errorMessage = isUpdate
          ? 'No se pudo actualizar el monitoreo'
          : 'No se pudo registrar el monitoreo';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> _saveHealthEvent(
    HealthEvent event, {
    required bool isUpdate,
  }) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final saved = isUpdate
          ? await _monitoringApiService.updateHealthEvent(event)
          : await _monitoringApiService.createHealthEvent(event);

      if (isUpdate) {
        _healthEvents = _healthEvents
            .map((item) => item.id == saved.id ? saved : item)
            .toList();
      } else {
        _healthEvents = [saved, ..._healthEvents];
      }
      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return false;
    } catch (_) {
      _errorMessage = isUpdate
          ? 'No se pudo actualizar el evento sanitario'
          : 'No se pudo registrar el evento sanitario';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  List<FlockMonitoring> _collapseMonitoringRows(List<FlockMonitoring> records) {
    final latestByBatch = <int, FlockMonitoring>{};
    for (final record in records) {
      latestByBatch.putIfAbsent(record.loteId, () => record);
    }
    final collapsed = latestByBatch.values.toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    return collapsed;
  }
}

