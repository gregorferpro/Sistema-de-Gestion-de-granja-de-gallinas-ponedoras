import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/monitoring_controller.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../core/widgets/custom_button.dart';
import '../../core/widgets/custom_dropdown.dart';
import '../../core/widgets/custom_text_field.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/section_title.dart';
import '../../models/flock_batch.dart';
import '../../models/flock_monitoring.dart';
import '../../models/flock_risk_prediction.dart';
import '../../models/health_event.dart';

class MonitoringPage extends StatefulWidget {
  const MonitoringPage({
    this.rol = AppConstants.roleAdmin,
    this.selectedPath = '/admin/monitoring',
    this.pageTitle = 'Monitoreo',
    super.key,
  });

  final String rol;
  final String selectedPath;
  final String pageTitle;

  @override
  State<MonitoringPage> createState() => _MonitoringPageState();
}

class _MonitoringPageState extends State<MonitoringPage> {
  static const Map<String, String> _stageLabels = {
    'DEVELOPMENT': 'Desarrollo',
    'PRODUCTION': 'Produccion',
  };

  static const Map<String, String> _healthStatusLabels = {
    'NORMAL': 'Normal',
    'ALERT': 'Alerta',
    'CRITICAL': 'Critico',
  };

  static const Map<String, String> _eventTypeLabels = {
    'VACCINE': 'Vacuna',
    'TREATMENT': 'Tratamiento',
    'DISEASE': 'Enfermedad',
    'OBSERVATION': 'Observacion',
  };

  static const Map<String, String> _riskLevelLabels = {
    'NORMAL': 'Normal',
    'OBSERVATION': 'Observacion',
    'ALERT': 'Alerta',
    'CRITICAL': 'Critico',
  };

  final _monitoringFormKey = GlobalKey<FormState>();
  final _eventFormKey = GlobalKey<FormState>();

  final _monitoringDateController = TextEditingController();
  final _aliveBirdsController = TextEditingController();
  final _dailyMortalityController = TextEditingController();
  final _averageWeightController = TextEditingController();
  final _temperatureController = TextEditingController();
  final _humidityController = TextEditingController();
  final _monitoringObservationsController = TextEditingController();
  final _monitoringSearchController = TextEditingController();

  final _eventDateController = TextEditingController();
  final _eventDescriptionController = TextEditingController();
  final _eventResponsibleController = TextEditingController();
  final _eventSearchController = TextEditingController();

  FlockMonitoring? _editingMonitoring;
  HealthEvent? _editingEvent;

  int _selectedSection = 0;
  int? _selectedMonitoringBatchId;
  int? _selectedEventBatchId;
  DateTime? _selectedMonitoringDate;
  DateTime? _selectedEventDate;
  String _selectedMonitoringStage = 'DEVELOPMENT';
  bool _isMonitoringStageManuallySelected = false;
  String _selectedHealthStatus = 'NORMAL';
  String _selectedEventType = 'VACCINE';

  @override
  void initState() {
    super.initState();
    _monitoringSearchController.addListener(() => setState(() {}));
    _eventSearchController.addListener(() => setState(() {}));

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<MonitoringController>().loadInitialData();
    });
  }

  @override
  void dispose() {
    _monitoringDateController.dispose();
    _aliveBirdsController.dispose();
    _dailyMortalityController.dispose();
    _averageWeightController.dispose();
    _temperatureController.dispose();
    _humidityController.dispose();
    _monitoringObservationsController.dispose();
    _monitoringSearchController.dispose();
    _eventDateController.dispose();
    _eventDescriptionController.dispose();
    _eventResponsibleController.dispose();
    _eventSearchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      rol: widget.rol,
      selectedPath: widget.selectedPath,
      title: widget.pageTitle,
      child: Consumer<MonitoringController>(
        builder: (context, monitoringController, _) {
          final filteredMonitoring = _filterMonitoring(
            monitoringController.monitoringRecords,
          );
          final filteredEvents = _filterEvents(
            monitoringController.healthEvents,
          );

          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionTitle(
                  title: 'Monitoreo avícola',
                  subtitle:
                      'Registro sanitario y ambiental con datos reales del backend.',
                ),
                if (monitoringController.errorMessage != null) ...[
                  const SizedBox(height: 16),
                  _ErrorBanner(
                    message: monitoringController.errorMessage!,
                    onRetry: monitoringController.refresh,
                    onClose: monitoringController.clearError,
                  ),
                ],
                const SizedBox(height: 16),
                _MonitoringSummary(
                  monitoringCount:
                      monitoringController.monitoringRecords.length,
                  eventsCount: monitoringController.healthEvents.length,
                  activeBatches: monitoringController.activeBatches.length,
                ),
                const SizedBox(height: 16),
                SegmentedButton<int>(
                  segments: const [
                    ButtonSegment(
                      value: 0,
                      icon: Icon(Icons.monitor_heart_rounded),
                      label: Text('Monitoreo'),
                    ),
                    ButtonSegment(
                      value: 1,
                      icon: Icon(Icons.vaccines_outlined),
                      label: Text('Eventos sanitarios'),
                    ),
                  ],
                  selected: {_selectedSection},
                  onSelectionChanged: (selection) {
                    setState(() => _selectedSection = selection.first);
                  },
                ),
                const SizedBox(height: 18),
                if (_selectedSection == 0)
                  _buildMonitoringSection(
                    monitoringController,
                    filteredMonitoring,
                  )
                else
                  _buildEventsSection(monitoringController, filteredEvents),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildMonitoringSection(
    MonitoringController monitoringController,
    List<FlockMonitoring> filteredMonitoring,
  ) {
    final selectedBatchId = _resolveSelectedMonitoringBatchId(
      monitoringController.activeBatches,
    );
    final selectedBatchCode = _batchCodeFor(
      selectedBatchId,
      monitoringController.activeBatches,
    );
    final riskPrediction = _riskPredictionForSelection(
      controller: monitoringController,
      selectedBatchId: selectedBatchId,
    );
    final selectedStage = _effectiveMonitoringStage(
      batches: monitoringController.activeBatches,
      selectedBatchId: selectedBatchId,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 1100;

        final form = _MonitoringForm(
          formKey: _monitoringFormKey,
          batches: monitoringController.activeBatches,
          dateController: _monitoringDateController,
          aliveBirdsController: _aliveBirdsController,
          dailyMortalityController: _dailyMortalityController,
          averageWeightController: _averageWeightController,
          temperatureController: _temperatureController,
          humidityController: _humidityController,
          observationsController: _monitoringObservationsController,
          selectedBatchId: _selectedMonitoringBatchId,
          selectedStage: selectedStage,
          selectedHealthStatus: _selectedHealthStatus,
          editingMonitoring: _editingMonitoring,
          isSaving: monitoringController.isSaving,
          stageLabels: _stageLabels,
          healthStatusLabels: _healthStatusLabels,
          onBatchChanged: _setMonitoringBatchId,
          onStageChanged: _setMonitoringStage,
          onHealthStatusChanged: _setHealthStatus,
          onPickDate: _pickMonitoringDate,
          onSubmit: () => _submitMonitoring(monitoringController),
          onClear: _clearMonitoringForm,
        );

        final panel = _MonitoringPanel(
          records: filteredMonitoring,
          searchController: _monitoringSearchController,
          isLoading: monitoringController.isLoading,
          stageLabels: _stageLabels,
          healthStatusLabels: _healthStatusLabels,
          riskLevelLabels: _riskLevelLabels,
          onRefresh: monitoringController.refresh,
          onShowDetail: _showMonitoringDetail,
          onEdit: _startEditMonitoring,
          onDelete: (record) => _deleteMonitoring(monitoringController, record),
        );

        final riskCard = _MonitoringRiskCard(
          selectedBatchCode: selectedBatchCode,
          prediction: riskPrediction,
          isLoading: monitoringController.isRiskLoading,
          errorMessage: monitoringController.riskErrorMessage,
          riskLevelLabels: _riskLevelLabels,
        );

        if (isDesktop) {
          return Column(
            children: [
              riskCard,
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: 430, child: form),
                  const SizedBox(width: 18),
                  Expanded(child: panel),
                ],
              ),
            ],
          );
        }

        return Column(
          children: [
            riskCard,
            const SizedBox(height: 12),
            form,
            const SizedBox(height: 16),
            panel,
          ],
        );
      },
    );
  }

  Widget _buildEventsSection(
    MonitoringController monitoringController,
    List<HealthEvent> filteredEvents,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 1100;

        final form = _HealthEventForm(
          formKey: _eventFormKey,
          batches: monitoringController.activeBatches,
          dateController: _eventDateController,
          descriptionController: _eventDescriptionController,
          responsibleController: _eventResponsibleController,
          selectedBatchId: _selectedEventBatchId,
          selectedEventType: _selectedEventType,
          editingEvent: _editingEvent,
          isSaving: monitoringController.isSaving,
          eventTypeLabels: _eventTypeLabels,
          onBatchChanged: _setEventBatchId,
          onEventTypeChanged: _setEventType,
          onPickDate: _pickEventDate,
          onSubmit: () => _submitEvent(monitoringController),
          onClear: _clearEventForm,
        );

        final panel = _HealthEventsPanel(
          events: filteredEvents,
          searchController: _eventSearchController,
          isLoading: monitoringController.isLoading,
          eventTypeLabels: _eventTypeLabels,
          onRefresh: monitoringController.refresh,
          onShowDetail: _showEventDetail,
          onEdit: _startEditEvent,
          onDelete: (event) => _deleteEvent(monitoringController, event),
        );

        if (isDesktop) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: 430, child: form),
              const SizedBox(width: 18),
              Expanded(child: panel),
            ],
          );
        }

        return Column(children: [form, const SizedBox(height: 16), panel]);
      },
    );
  }

  List<FlockMonitoring> _filterMonitoring(List<FlockMonitoring> records) {
    final query = _monitoringSearchController.text.trim().toLowerCase();
    if (query.isEmpty) return records;

    return records.where((item) {
      final healthLabel =
          (_healthStatusLabels[item.estadoSalud] ?? item.estadoSalud)
              .toLowerCase();
      final etiquetaRiesgo =
          (_riskLevelLabels[item.nivelRiesgo] ?? item.nivelRiesgo)
              .toLowerCase();
      final stageLabel = (_stageLabels[item.loteEtapa] ?? item.loteEtapa)
          .toLowerCase();
      return item.loteCodigo.toLowerCase().contains(query) ||
          item.observaciones.toLowerCase().contains(query) ||
          item.loteEtapa.toLowerCase().contains(query) ||
          stageLabel.contains(query) ||
          item.estadoSalud.toLowerCase().contains(query) ||
          item.nivelRiesgo.toLowerCase().contains(query) ||
          healthLabel.contains(query) ||
          etiquetaRiesgo.contains(query) ||
          Formatters.date(item.date).contains(query);
    }).toList();
  }

  List<HealthEvent> _filterEvents(List<HealthEvent> events) {
    final query = _eventSearchController.text.trim().toLowerCase();
    if (query.isEmpty) return events;

    return events.where((item) {
      final eventLabel = (_eventTypeLabels[item.eventType] ?? item.eventType)
          .toLowerCase();
      return item.loteCodigo.toLowerCase().contains(query) ||
          item.description.toLowerCase().contains(query) ||
          item.responsible.toLowerCase().contains(query) ||
          item.eventType.toLowerCase().contains(query) ||
          eventLabel.contains(query) ||
          Formatters.date(item.date).contains(query);
    }).toList();
  }

  int? _resolveSelectedMonitoringBatchId(List<FlockBatch> batches) {
    if (_selectedMonitoringBatchId != null &&
        batches.any((loteId) => loteId.id == _selectedMonitoringBatchId)) {
      return _selectedMonitoringBatchId;
    }
    if (batches.isEmpty) return null;
    return batches.first.id;
  }

  String _batchCodeFor(int? loteId, List<FlockBatch> batches) {
    if (loteId == null) return 'Sin lote seleccionado';
    for (final batch in batches) {
      if (batch.id == loteId) return batch.codigo;
    }
    return 'Lote #$loteId';
  }

  FlockBatch? _batchById(int loteId, List<FlockBatch> batches) {
    for (final batch in batches) {
      if (batch.id == loteId) return batch;
    }
    return null;
  }

  String _effectiveMonitoringStage({
    required List<FlockBatch> batches,
    required int? selectedBatchId,
  }) {
    if (_isMonitoringStageManuallySelected) {
      return _selectedMonitoringStage;
    }
    final loteId = selectedBatchId ?? _selectedMonitoringBatchId;
    if (loteId != null) {
      final selectedBatch = _batchById(loteId, batches);
      if (selectedBatch != null) return selectedBatch.stage;
    }
    return _selectedMonitoringStage;
  }

  FlockRiskPrediction? _riskPredictionForSelection({
    required MonitoringController controller,
    required int? selectedBatchId,
  }) {
    if (selectedBatchId == null) return null;

    final selectedRisk = controller.selectedBatchRisk;
    if (selectedRisk != null &&
        controller.selectedBatchRiskBatchId == selectedBatchId) {
      return selectedRisk;
    }

    FlockMonitoring? latestRecord;
    for (final record in controller.monitoringRecords) {
      if (record.loteId == selectedBatchId) {
        latestRecord = record;
        break;
      }
    }
    if (latestRecord == null) return null;

    return FlockRiskPrediction(
      loteId: latestRecord.loteId,
      loteCodigo: latestRecord.loteCodigo,
      monitoringId: latestRecord.id,
      monitoringDate: latestRecord.date,
      puntajeRiesgo: latestRecord.puntajeRiesgo,
      nivelRiesgo: latestRecord.nivelRiesgo,
      etiquetaRiesgo: latestRecord.etiquetaRiesgo,
      razonesRiesgo: latestRecord.razonesRiesgo,
      recomendaciones: latestRecord.recomendaciones,
      sugerenciasVacunas: latestRecord.sugerenciasVacunas,
      resumenPrediccion: latestRecord.resumenPrediccion,
      esParcial: latestRecord.esParcial,
    );
  }

  Future<void> _submitMonitoring(MonitoringController controller) async {
    if (!_monitoringFormKey.currentState!.validate()) return;

    final loteId =
        _selectedMonitoringBatchId ??
        (controller.activeBatches.isNotEmpty
            ? controller.activeBatches.first.id
            : null);
    if (loteId == null) {
      _showMessage('No hay lotes activos disponibles', isError: true);
      return;
    }
    if (_selectedMonitoringBatchId != loteId) {
      _selectedMonitoringBatchId = loteId;
    }

    if (_selectedMonitoringDate == null) {
      _showMessage('La fecha es obligatoria', isError: true);
      return;
    }

    final stageToPersist = _effectiveMonitoringStage(
      batches: controller.activeBatches,
      selectedBatchId: loteId,
    );
    final selectedBatch = _batchById(loteId, controller.activeBatches);
    if (selectedBatch != null && selectedBatch.stage != stageToPersist) {
      final stageUpdated = await controller.updateBatchStage(
        loteId: loteId,
        stage: stageToPersist,
      );
      if (!mounted) return;
      if (!stageUpdated) {
        _showMessage(
          controller.errorMessage ?? 'No se pudo actualizar la etapa del lote',
          isError: true,
        );
        return;
      }
    }

    final avesVivas = int.parse(_aliveBirdsController.text.trim());
    final mortalidadDiaria = int.parse(_dailyMortalityController.text.trim());
    if (mortalidadDiaria > avesVivas) {
      _showMessage(
        'La mortalidad diaria no puede superar aves vivas',
        isError: true,
      );
      return;
    }

    final record = FlockMonitoring(
      id: _editingMonitoring?.id ?? 0,
      loteId: loteId,
      loteCodigo: _editingMonitoring?.loteCodigo ?? '',
      date: _selectedMonitoringDate!,
      avesVivas: avesVivas,
      mortalidadDiaria: mortalidadDiaria,
      pesoPromedio: _parseDouble(_averageWeightController.text.trim()),
      temperature: _parseDouble(_temperatureController.text.trim()),
      humidity: _parseDouble(_humidityController.text.trim()),
      estadoSalud: _selectedHealthStatus,
      observaciones: _monitoringObservationsController.text.trim(),
      creadoPorId: _editingMonitoring?.creadoPorId,
      creadoEn: _editingMonitoring?.creadoEn,
    );

    final success = _editingMonitoring == null
        ? await controller.createMonitoring(record)
        : await controller.updateMonitoring(record);

    if (!mounted) return;
    if (success) {
      _showMessage(
        _editingMonitoring == null
            ? 'Monitoreo registrado correctamente'
            : 'Monitoreo actualizado correctamente',
      );
      _clearMonitoringForm();
      return;
    }

    _showMessage(
      controller.errorMessage ?? 'No se pudo guardar el monitoreo',
      isError: true,
    );
  }

  Future<void> _submitEvent(MonitoringController controller) async {
    if (!_eventFormKey.currentState!.validate()) return;

    final loteId =
        _selectedEventBatchId ??
        (controller.activeBatches.isNotEmpty
            ? controller.activeBatches.first.id
            : null);
    if (loteId == null) {
      _showMessage('No hay lotes activos disponibles', isError: true);
      return;
    }

    if (_selectedEventDate == null) {
      _showMessage('La fecha es obligatoria', isError: true);
      return;
    }

    final event = HealthEvent(
      id: _editingEvent?.id ?? 0,
      loteId: loteId,
      loteCodigo: _editingEvent?.loteCodigo ?? '',
      date: _selectedEventDate!,
      eventType: _selectedEventType,
      description: _eventDescriptionController.text.trim(),
      responsible: _eventResponsibleController.text.trim(),
      creadoPorId: _editingEvent?.creadoPorId,
      creadoEn: _editingEvent?.creadoEn,
    );

    final success = _editingEvent == null
        ? await controller.createHealthEvent(event)
        : await controller.updateHealthEvent(event);

    if (!mounted) return;
    if (success) {
      _showMessage(
        _editingEvent == null
            ? 'Evento sanitario registrado correctamente'
            : 'Evento sanitario actualizado correctamente',
      );
      _clearEventForm();
      return;
    }

    _showMessage(
      controller.errorMessage ?? 'No se pudo guardar el evento sanitario',
      isError: true,
    );
  }

  void _startEditMonitoring(FlockMonitoring record) {
    setState(() {
      _editingMonitoring = record;
      _selectedMonitoringBatchId = record.loteId;
      _selectedMonitoringDate = record.date;
      _monitoringDateController.text = Formatters.date(record.date);
      _aliveBirdsController.text = record.avesVivas.toString();
      _dailyMortalityController.text = record.mortalidadDiaria.toString();
      _averageWeightController.text =
          record.pesoPromedio?.toStringAsFixed(2) ?? '';
      _temperatureController.text =
          record.temperature?.toStringAsFixed(2) ?? '';
      _humidityController.text = record.humidity?.toStringAsFixed(2) ?? '';
      _selectedMonitoringStage = record.loteEtapa;
      _isMonitoringStageManuallySelected = false;
      _selectedHealthStatus = record.estadoSalud;
      _monitoringObservationsController.text = record.observaciones;
    });
    context.read<MonitoringController>().loadBatchRisk(record.loteId);
  }

  void _startEditEvent(HealthEvent event) {
    setState(() {
      _editingEvent = event;
      _selectedEventBatchId = event.loteId;
      _selectedEventDate = event.date;
      _eventDateController.text = Formatters.date(event.date);
      _selectedEventType = event.eventType;
      _eventDescriptionController.text = event.description;
      _eventResponsibleController.text = event.responsible;
    });
  }

  Future<void> _deleteMonitoring(
    MonitoringController controller,
    FlockMonitoring record,
  ) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Eliminar monitoreo',
      message: 'Deseas eliminar el monitoreo del lote ${record.loteCodigo}?',
      confirmLabel: 'Eliminar',
    );
    if (!confirmed) return;

    final success = await controller.deleteMonitoring(record.id);
    if (!mounted) return;

    if (success) {
      if (_editingMonitoring?.id == record.id) _clearMonitoringForm();
      _showMessage('Monitoreo eliminado correctamente');
      return;
    }

    _showMessage(
      controller.errorMessage ?? 'No se pudo eliminar el monitoreo',
      isError: true,
    );
  }

  Future<void> _deleteEvent(
    MonitoringController controller,
    HealthEvent event,
  ) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Eliminar evento sanitario',
      message: 'Deseas eliminar este evento del lote ${event.loteCodigo}?',
      confirmLabel: 'Eliminar',
    );
    if (!confirmed) return;

    final success = await controller.deleteHealthEvent(event.id);
    if (!mounted) return;

    if (success) {
      if (_editingEvent?.id == event.id) _clearEventForm();
      _showMessage('Evento sanitario eliminado correctamente');
      return;
    }

    _showMessage(
      controller.errorMessage ?? 'No se pudo eliminar el evento sanitario',
      isError: true,
    );
  }

  Future<void> _pickMonitoringDate() async {
    final initialDate = _selectedMonitoringDate ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      locale: const Locale('es', 'BO'),
    );

    if (picked == null) return;
    setState(() {
      _selectedMonitoringDate = picked;
      _monitoringDateController.text = Formatters.date(picked);
    });
  }

  Future<void> _pickEventDate() async {
    final initialDate = _selectedEventDate ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      locale: const Locale('es', 'BO'),
    );

    if (picked == null) return;
    setState(() {
      _selectedEventDate = picked;
      _eventDateController.text = Formatters.date(picked);
    });
  }

  void _setMonitoringBatchId(int? value) {
    final controller = context.read<MonitoringController>();
    final nextStage = value == null
        ? _selectedMonitoringStage
        : (_batchById(value, controller.activeBatches)?.stage ??
              _selectedMonitoringStage);
    setState(() {
      _selectedMonitoringBatchId = value;
      _selectedMonitoringStage = nextStage;
      _isMonitoringStageManuallySelected = false;
    });
    if (value != null) {
      controller.loadBatchRisk(value);
    }
  }

  void _setEventBatchId(int? value) {
    setState(() => _selectedEventBatchId = value);
  }

  void _setHealthStatus(String? value) {
    if (value == null) return;
    setState(() => _selectedHealthStatus = value);
  }

  void _setMonitoringStage(String? value) {
    if (value == null) return;
    setState(() {
      _selectedMonitoringStage = value;
      _isMonitoringStageManuallySelected = true;
    });
  }

  void _setEventType(String? value) {
    if (value == null) return;
    setState(() => _selectedEventType = value);
  }

  void _showMonitoringDetail(FlockMonitoring record) {
    showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Detalle de monitoreo'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _DetailLine(label: 'Lote', value: record.loteCodigo),
                _DetailLine(
                  label: 'Etapa',
                  value: _stageLabels[record.loteEtapa] ?? record.loteEtapa,
                ),
                _DetailLine(
                  label: 'Fecha',
                  value: Formatters.date(record.date),
                ),
                _DetailLine(label: 'Aves vivas', value: '${record.avesVivas}'),
                _DetailLine(
                  label: 'Mortalidad',
                  value: '${record.mortalidadDiaria}',
                ),
                _DetailLine(
                  label: 'Peso prom.',
                  value: record.pesoPromedio?.toStringAsFixed(2) ?? '-',
                ),
                _DetailLine(
                  label: 'Temperatura',
                  value: record.temperature?.toStringAsFixed(2) ?? '-',
                ),
                _DetailLine(
                  label: 'Humedad',
                  value: record.humidity?.toStringAsFixed(2) ?? '-',
                ),
                _DetailLine(
                  label: 'Estado',
                  value:
                      _healthStatusLabels[record.estadoSalud] ??
                      record.estadoSalud,
                ),
                _DetailLine(
                  label: 'Riesgo (%)',
                  value: '${record.puntajeRiesgo}',
                ),
                _DetailLine(
                  label: 'Nivel de riesgo',
                  value:
                      _riskLevelLabels[record.nivelRiesgo] ??
                      record.nivelRiesgo,
                ),
                if (record.resumenPrediccion.trim().isNotEmpty)
                  _DetailLine(
                    label: 'Resumen',
                    value: record.resumenPrediccion.trim(),
                  ),
                if (record.recomendaciones.isNotEmpty)
                  _DetailLine(
                    label: 'Recomendaciones',
                    value: _formatBulletList(record.recomendaciones),
                  ),
                if (record.sugerenciasVacunas.isNotEmpty)
                  _DetailLine(
                    label: 'Sugerencia de vacuna',
                    value: _formatBulletList(record.sugerenciasVacunas),
                  ),
                _DetailLine(
                  label: 'Observaciones',
                  value: record.observaciones.isEmpty
                      ? '-'
                      : record.observaciones,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cerrar'),
            ),
          ],
        );
      },
    );
  }

  void _showEventDetail(HealthEvent event) {
    showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Detalle de evento sanitario'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _DetailLine(label: 'Lote', value: event.loteCodigo),
              _DetailLine(label: 'Fecha', value: Formatters.date(event.date)),
              _DetailLine(
                label: 'Tipo',
                value: _eventTypeLabels[event.eventType] ?? event.eventType,
              ),
              _DetailLine(label: 'Responsable', value: event.responsible),
              _DetailLine(label: 'Descripcion', value: event.description),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cerrar'),
            ),
          ],
        );
      },
    );
  }

  void _clearMonitoringForm() {
    final batches = context.read<MonitoringController>().activeBatches;
    final fallbackStage = _selectedMonitoringBatchId == null
        ? _selectedMonitoringStage
        : (_batchById(_selectedMonitoringBatchId!, batches)?.stage ??
              _selectedMonitoringStage);
    setState(() {
      _editingMonitoring = null;
      _selectedMonitoringDate = null;
      _selectedMonitoringStage = fallbackStage;
      _isMonitoringStageManuallySelected = false;
      _selectedHealthStatus = 'NORMAL';
      _monitoringDateController.clear();
      _aliveBirdsController.clear();
      _dailyMortalityController.clear();
      _averageWeightController.clear();
      _temperatureController.clear();
      _humidityController.clear();
      _monitoringObservationsController.clear();
    });
  }

  void _clearEventForm() {
    setState(() {
      _editingEvent = null;
      _selectedEventDate = null;
      _selectedEventType = 'VACCINE';
      _eventDateController.clear();
      _eventDescriptionController.clear();
      _eventResponsibleController.clear();
    });
  }

  double? _parseDouble(String value) {
    if (value.isEmpty) return null;
    return double.tryParse(value.replaceAll(',', '.'));
  }

  String _formatBulletList(List<String> items) {
    if (items.isEmpty) return '-';
    return '? ${items.join('\n? ')}';
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppTheme.danger : null,
      ),
    );
  }
}

class _MonitoringRiskCard extends StatelessWidget {
  const _MonitoringRiskCard({
    required this.selectedBatchCode,
    required this.prediction,
    required this.isLoading,
    required this.errorMessage,
    required this.riskLevelLabels,
  });

  final String selectedBatchCode;
  final FlockRiskPrediction? prediction;
  final bool isLoading;
  final String? errorMessage;
  final Map<String, String> riskLevelLabels;

  @override
  Widget build(BuildContext context) {
    final Color borderColor;
    final Color backgroundColor;
    final Color accentColor;
    if (prediction == null) {
      borderColor = AppTheme.border;
      backgroundColor = AppTheme.surface;
      accentColor = AppTheme.textMuted;
    } else {
      accentColor = _riskColor(prediction!.nivelRiesgo);
      borderColor = accentColor.withValues(alpha: 0.38);
      backgroundColor = _riskSoftColor(prediction!.nivelRiesgo);
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor),
        color: backgroundColor,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.auto_graph_rounded,
                  color: accentColor,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Prediccion del lote',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      selectedBatchCode,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              if (prediction != null)
                _RiskLevelChip(
                  nivelRiesgo: prediction!.nivelRiesgo,
                  puntajeRiesgo: prediction!.puntajeRiesgo,
                  riskLevelLabels: riskLevelLabels,
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (prediction == null)
            _InlineInfo(
              icon: Icons.info_outline_rounded,
              message:
                  errorMessage ??
                  'Selecciona un lote y registra monitoreos para ver la alerta temprana.',
            )
          else ...[
            Text(
              '${prediction!.puntajeRiesgo}%',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: accentColor,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              prediction!.etiquetaRiesgo,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: prediction!.puntajeRiesgo.clamp(0, 100) / 100,
                minHeight: 10,
                color: accentColor,
                backgroundColor: const Color(0xFFE7D6CF),
              ),
            ),
            const SizedBox(height: 12),
            _RiskListBlock(
              title: 'Motivos detectados',
              icon: Icons.fact_check_outlined,
              items: prediction!.razonesRiesgo,
            ),
            const SizedBox(height: 10),
            _RiskListBlock(
              title: 'Recomendaciones',
              icon: Icons.tips_and_updates_outlined,
              items: prediction!.recomendaciones,
            ),
            const SizedBox(height: 10),
            _RiskListBlock(
              title: 'Sugerencia de vacuna',
              icon: Icons.vaccines_outlined,
              items: prediction!.sugerenciasVacunas,
            ),
            if (prediction!.resumenPrediccion.trim().isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                prediction!.resumenPrediccion.trim(),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppTheme.textMuted,
                  height: 1.35,
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Color _riskColor(String level) {
    return switch (level.trim().toUpperCase()) {
      'NORMAL' => const Color(0xFF1E7A34),
      'OBSERVATION' => const Color(0xFFBE7A00),
      'ALERT' => const Color(0xFFD45700),
      'CRITICAL' => const Color(0xFFB0180F),
      _ => AppTheme.textMuted,
    };
  }

  Color _riskSoftColor(String level) {
    return switch (level.trim().toUpperCase()) {
      'NORMAL' => const Color(0xFFF1FBF4),
      'OBSERVATION' => const Color(0xFFFFF8EA),
      'ALERT' => const Color(0xFFFFF2EA),
      'CRITICAL' => const Color(0xFFFFEEEE),
      _ => AppTheme.surface,
    };
  }
}

class _RiskLevelChip extends StatelessWidget {
  const _RiskLevelChip({
    required this.nivelRiesgo,
    required this.puntajeRiesgo,
    required this.riskLevelLabels,
  });

  final String nivelRiesgo;
  final int puntajeRiesgo;
  final Map<String, String> riskLevelLabels;

  @override
  Widget build(BuildContext context) {
    final color = switch (nivelRiesgo.trim().toUpperCase()) {
      'NORMAL' => const Color(0xFF1E7A34),
      'OBSERVATION' => const Color(0xFFBE7A00),
      'ALERT' => const Color(0xFFD45700),
      'CRITICAL' => const Color(0xFFB0180F),
      _ => AppTheme.textMuted,
    };
    final label =
        riskLevelLabels[nivelRiesgo.trim().toUpperCase()] ?? nivelRiesgo;

    return Chip(
      visualDensity: VisualDensity.compact,
      side: BorderSide(color: color.withValues(alpha: 0.25)),
      backgroundColor: color.withValues(alpha: 0.12),
      label: Text(
        '$label · $puntajeRiesgo%',
        style: TextStyle(color: color, fontWeight: FontWeight.w800),
      ),
    );
  }
}

class _RiskListBlock extends StatelessWidget {
  const _RiskListBlock({
    required this.title,
    required this.icon,
    required this.items,
  });

  final String title;
  final IconData icon;
  final List<String> items;

  @override
  Widget build(BuildContext context) {
    final list = items.isEmpty ? const ['Sin elementos registrados.'] : items;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 17, color: AppTheme.warmBrown),
            const SizedBox(width: 6),
            Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(color: AppTheme.warmBrown),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ...list.map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: 3),
            child: Text(
              '? $item',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ),
      ],
    );
  }
}

class _MonitoringSummary extends StatelessWidget {
  const _MonitoringSummary({
    required this.monitoringCount,
    required this.eventsCount,
    required this.activeBatches,
  });

  final int monitoringCount;
  final int eventsCount;
  final int activeBatches;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        _SummaryCard(
          icon: Icons.monitor_heart_rounded,
          label: 'Monitoreos',
          value: monitoringCount.toString(),
        ),
        _SummaryCard(
          icon: Icons.vaccines_outlined,
          label: 'Eventos',
          value: eventsCount.toString(),
        ),
        _SummaryCard(
          icon: Icons.view_module_rounded,
          label: 'Lotes activos',
          value: activeBatches.toString(),
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 170),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: AppTheme.surface,
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: AppTheme.primaryGreen),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: Theme.of(context).textTheme.bodyMedium),
              Text(value, style: Theme.of(context).textTheme.titleLarge),
            ],
          ),
        ],
      ),
    );
  }
}

class _MonitoringForm extends StatelessWidget {
  const _MonitoringForm({
    required this.formKey,
    required this.batches,
    required this.dateController,
    required this.aliveBirdsController,
    required this.dailyMortalityController,
    required this.averageWeightController,
    required this.temperatureController,
    required this.humidityController,
    required this.observationsController,
    required this.selectedBatchId,
    required this.selectedStage,
    required this.selectedHealthStatus,
    required this.editingMonitoring,
    required this.isSaving,
    required this.stageLabels,
    required this.healthStatusLabels,
    required this.onBatchChanged,
    required this.onStageChanged,
    required this.onHealthStatusChanged,
    required this.onPickDate,
    required this.onSubmit,
    required this.onClear,
  });

  final GlobalKey<FormState> formKey;
  final List<FlockBatch> batches;
  final TextEditingController dateController;
  final TextEditingController aliveBirdsController;
  final TextEditingController dailyMortalityController;
  final TextEditingController averageWeightController;
  final TextEditingController temperatureController;
  final TextEditingController humidityController;
  final TextEditingController observationsController;
  final int? selectedBatchId;
  final String selectedStage;
  final String selectedHealthStatus;
  final FlockMonitoring? editingMonitoring;
  final bool isSaving;
  final Map<String, String> stageLabels;
  final Map<String, String> healthStatusLabels;
  final ValueChanged<int?> onBatchChanged;
  final ValueChanged<String?> onStageChanged;
  final ValueChanged<String?> onHealthStatusChanged;
  final VoidCallback onPickDate;
  final VoidCallback onSubmit;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final isEditing = editingMonitoring != null;
    final hasBatches = batches.isNotEmpty;
    final hasSelectedBatch =
        selectedBatchId != null &&
        batches.any((loteId) => loteId.id == selectedBatchId);
    final effectiveBatchId = hasSelectedBatch
        ? selectedBatchId
        : (hasBatches ? batches.first.id : null);
    final effectiveStage = stageLabels.containsKey(selectedStage)
        ? selectedStage
        : (stageLabels.keys.isNotEmpty ? stageLabels.keys.first : null);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                isEditing ? 'Editar monitoreo' : 'Registrar monitoreo',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              if (!hasBatches)
                const _InlineInfo(
                  icon: Icons.info_outline_rounded,
                  message: 'No hay lotes activos para registrar monitoreo.',
                )
              else
                CustomDropdown<int>(
                  key: ValueKey(effectiveBatchId),
                  label: 'Lote',
                  value: effectiveBatchId,
                  items: batches
                      .map(
                        (loteId) => DropdownMenuItem<int>(
                          value: loteId.id,
                          child: Text(loteId.codigo),
                        ),
                      )
                      .toList(),
                  onChanged: onBatchChanged,
                  validator: (value) =>
                      value == null ? 'Lote es obligatorio' : null,
                ),
              if (hasBatches) ...[
                const SizedBox(height: 14),
                CustomDropdown<String>(
                  key: ValueKey(effectiveStage),
                  label: 'Etapa',
                  value: effectiveStage,
                  items: stageLabels.entries
                      .map(
                        (entry) => DropdownMenuItem<String>(
                          value: entry.key,
                          child: Text(entry.value),
                        ),
                      )
                      .toList(),
                  onChanged: onStageChanged,
                  validator: (value) =>
                      value == null ? 'Etapa es obligatoria' : null,
                ),
              ],
              const SizedBox(height: 14),
              CustomTextField(
                label: 'Fecha',
                controller: dateController,
                readOnly: true,
                prefixIcon: Icons.date_range_rounded,
                onTap: onPickDate,
                validator: (value) =>
                    Validators.required(value, fieldName: 'Fecha'),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: CustomTextField(
                      label: 'Aves vivas',
                      controller: aliveBirdsController,
                      keyboardType: TextInputType.number,
                      prefixIcon: Icons.pets_outlined,
                      validator: (value) => Validators.positiveNumber(
                        value,
                        fieldName: 'Aves vivas',
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: CustomTextField(
                      label: 'Mortalidad diaria',
                      controller: dailyMortalityController,
                      keyboardType: TextInputType.number,
                      prefixIcon: Icons.warning_amber_rounded,
                      validator: _mortalityValidator,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: CustomTextField(
                      label: 'Peso prom. (kg)',
                      controller: averageWeightController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      prefixIcon: Icons.scale_outlined,
                      validator: _optionalDecimalValidator,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: CustomTextField(
                      label: 'Temperatura (C)',
                      controller: temperatureController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      prefixIcon: Icons.thermostat_rounded,
                      validator: _optionalDecimalValidator,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              CustomTextField(
                label: 'Humedad (%)',
                controller: humidityController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                prefixIcon: Icons.water_drop_outlined,
                validator: _optionalDecimalValidator,
              ),
              const SizedBox(height: 14),
              CustomDropdown<String>(
                key: ValueKey(selectedHealthStatus),
                label: 'Estado sanitario',
                value: selectedHealthStatus,
                items: healthStatusLabels.entries
                    .map(
                      (entry) => DropdownMenuItem<String>(
                        value: entry.key,
                        child: Text(entry.value),
                      ),
                    )
                    .toList(),
                onChanged: onHealthStatusChanged,
                validator: (value) =>
                    value == null ? 'Estado es obligatorio' : null,
              ),
              const SizedBox(height: 14),
              CustomTextField(
                label: 'Observaciones',
                controller: observationsController,
                prefixIcon: Icons.notes_rounded,
                maxLines: 2,
              ),
              const SizedBox(height: 20),
              CustomButton(
                label: isEditing ? 'Editar' : 'Registrar',
                icon: isEditing ? Icons.save_rounded : Icons.add_rounded,
                onPressed: hasBatches ? onSubmit : null,
                isLoading: isSaving,
                fullWidth: true,
              ),
              const SizedBox(height: 10),
              CustomButton(
                label: 'Limpiar',
                icon: Icons.cleaning_services_rounded,
                variant: CustomButtonVariant.secondary,
                onPressed: onClear,
                fullWidth: true,
              ),
            ],
          ),
        ),
      ),
    );
  }

  String? _mortalityValidator(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Mortalidad diaria es obligatoria';
    }
    final parsed = int.tryParse(value.trim());
    if (parsed == null || parsed < 0) {
      return 'Mortalidad diaria debe ser 0 o mayor';
    }
    return null;
  }

  String? _optionalDecimalValidator(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final parsed = double.tryParse(value.trim().replaceAll(',', '.'));
    if (parsed == null) return 'Número inválido';
    return null;
  }
}

class _MonitoringPanel extends StatelessWidget {
  const _MonitoringPanel({
    required this.records,
    required this.searchController,
    required this.isLoading,
    required this.stageLabels,
    required this.healthStatusLabels,
    required this.riskLevelLabels,
    required this.onRefresh,
    required this.onShowDetail,
    required this.onEdit,
    required this.onDelete,
  });

  final List<FlockMonitoring> records;
  final TextEditingController searchController;
  final bool isLoading;
  final Map<String, String> stageLabels;
  final Map<String, String> healthStatusLabels;
  final Map<String, String> riskLevelLabels;
  final VoidCallback onRefresh;
  final ValueChanged<FlockMonitoring> onShowDetail;
  final ValueChanged<FlockMonitoring> onEdit;
  final ValueChanged<FlockMonitoring> onDelete;

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.sizeOf(context).width >= 1100;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Registros de monitoreo',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  onPressed: isLoading ? null : onRefresh,
                  tooltip: 'Recargar',
                  icon: const Icon(Icons.refresh_rounded),
                ),
                if (isLoading)
                  const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            CustomTextField(
              label: 'Buscar por lote, estado u observaciones',
              controller: searchController,
              prefixIcon: Icons.search_rounded,
            ),
            const SizedBox(height: 14),
            if (isLoading && records.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (records.isEmpty)
              const EmptyState(
                title: 'No hay monitoreos para mostrar',
                message: 'Registra un monitoreo para comenzar.',
                icon: Icons.monitor_heart_outlined,
              )
            else if (isDesktop)
              _MonitoringTable(
                records: records,
                stageLabels: stageLabels,
                healthStatusLabels: healthStatusLabels,
                riskLevelLabels: riskLevelLabels,
                onShowDetail: onShowDetail,
                onEdit: onEdit,
                onDelete: onDelete,
              )
            else
              _MonitoringCards(
                records: records,
                stageLabels: stageLabels,
                healthStatusLabels: healthStatusLabels,
                riskLevelLabels: riskLevelLabels,
                onShowDetail: onShowDetail,
                onEdit: onEdit,
                onDelete: onDelete,
              ),
          ],
        ),
      ),
    );
  }
}

class _MonitoringTable extends StatelessWidget {
  const _MonitoringTable({
    required this.records,
    required this.stageLabels,
    required this.healthStatusLabels,
    required this.riskLevelLabels,
    required this.onShowDetail,
    required this.onEdit,
    required this.onDelete,
  });

  final List<FlockMonitoring> records;
  final Map<String, String> stageLabels;
  final Map<String, String> healthStatusLabels;
  final Map<String, String> riskLevelLabels;
  final ValueChanged<FlockMonitoring> onShowDetail;
  final ValueChanged<FlockMonitoring> onEdit;
  final ValueChanged<FlockMonitoring> onDelete;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columns: const [
          DataColumn(label: Text('Lote')),
          DataColumn(label: Text('Etapa')),
          DataColumn(label: Text('Fecha')),
          DataColumn(label: Text('Vivas')),
          DataColumn(label: Text('Mortalidad')),
          DataColumn(label: Text('Estado')),
          DataColumn(label: Text('Riesgo')),
          DataColumn(label: Text('Acciones')),
        ],
        rows: records.map((record) {
          return DataRow(
            onSelectChanged: (_) => onShowDetail(record),
            cells: [
              DataCell(Text(record.loteCodigo)),
              DataCell(Text(stageLabels[record.loteEtapa] ?? record.loteEtapa)),
              DataCell(Text(Formatters.date(record.date))),
              DataCell(Text(record.avesVivas.toString())),
              DataCell(Text(record.mortalidadDiaria.toString())),
              DataCell(
                Text(
                  healthStatusLabels[record.estadoSalud] ?? record.estadoSalud,
                ),
              ),
              DataCell(
                _RiskLevelChip(
                  nivelRiesgo: record.nivelRiesgo,
                  puntajeRiesgo: record.puntajeRiesgo,
                  riskLevelLabels: riskLevelLabels,
                ),
              ),
              DataCell(
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Detalle',
                      icon: const Icon(Icons.visibility_outlined),
                      visualDensity: VisualDensity.compact,
                      constraints: const BoxConstraints.tightFor(
                        width: 34,
                        height: 34,
                      ),
                      onPressed: () => onShowDetail(record),
                    ),
                    const SizedBox(width: 6),
                    IconButton(
                      tooltip: 'Editar',
                      icon: const Icon(Icons.edit_rounded),
                      visualDensity: VisualDensity.compact,
                      constraints: const BoxConstraints.tightFor(
                        width: 34,
                        height: 34,
                      ),
                      onPressed: () => onEdit(record),
                    ),
                    const SizedBox(width: 6),
                    IconButton(
                      tooltip: 'Eliminar',
                      icon: const Icon(Icons.delete_outline_rounded),
                      color: AppTheme.danger,
                      visualDensity: VisualDensity.compact,
                      constraints: const BoxConstraints.tightFor(
                        width: 34,
                        height: 34,
                      ),
                      onPressed: () => onDelete(record),
                    ),
                  ],
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }
}

class _MonitoringCards extends StatelessWidget {
  const _MonitoringCards({
    required this.records,
    required this.stageLabels,
    required this.healthStatusLabels,
    required this.riskLevelLabels,
    required this.onShowDetail,
    required this.onEdit,
    required this.onDelete,
  });

  final List<FlockMonitoring> records;
  final Map<String, String> stageLabels;
  final Map<String, String> healthStatusLabels;
  final Map<String, String> riskLevelLabels;
  final ValueChanged<FlockMonitoring> onShowDetail;
  final ValueChanged<FlockMonitoring> onEdit;
  final ValueChanged<FlockMonitoring> onDelete;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: records.map((record) {
        return Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            border: Border.all(color: AppTheme.border),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                record.loteCodigo,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text('Fecha: ${Formatters.date(record.date)}'),
              Text(
                'Etapa: ${stageLabels[record.loteEtapa] ?? record.loteEtapa}',
              ),
              Text('Aves vivas: ${record.avesVivas}'),
              Text('Mortalidad: ${record.mortalidadDiaria}'),
              Text(
                'Estado: ${healthStatusLabels[record.estadoSalud] ?? record.estadoSalud}',
              ),
              const SizedBox(height: 6),
              _RiskLevelChip(
                nivelRiesgo: record.nivelRiesgo,
                puntajeRiesgo: record.puntajeRiesgo,
                riskLevelLabels: riskLevelLabels,
              ),
              if (record.observaciones.isNotEmpty)
                Text('Obs: ${record.observaciones}'),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  CustomButton(
                    label: 'Detalle',
                    icon: Icons.visibility_outlined,
                    variant: CustomButtonVariant.secondary,
                    onPressed: () => onShowDetail(record),
                  ),
                  CustomButton(
                    label: 'Editar',
                    icon: Icons.edit_rounded,
                    variant: CustomButtonVariant.secondary,
                    onPressed: () => onEdit(record),
                  ),
                  CustomButton(
                    label: 'Eliminar',
                    icon: Icons.delete_outline_rounded,
                    variant: CustomButtonVariant.danger,
                    onPressed: () => onDelete(record),
                  ),
                ],
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class _HealthEventForm extends StatelessWidget {
  const _HealthEventForm({
    required this.formKey,
    required this.batches,
    required this.dateController,
    required this.descriptionController,
    required this.responsibleController,
    required this.selectedBatchId,
    required this.selectedEventType,
    required this.editingEvent,
    required this.isSaving,
    required this.eventTypeLabels,
    required this.onBatchChanged,
    required this.onEventTypeChanged,
    required this.onPickDate,
    required this.onSubmit,
    required this.onClear,
  });

  final GlobalKey<FormState> formKey;
  final List<FlockBatch> batches;
  final TextEditingController dateController;
  final TextEditingController descriptionController;
  final TextEditingController responsibleController;
  final int? selectedBatchId;
  final String selectedEventType;
  final HealthEvent? editingEvent;
  final bool isSaving;
  final Map<String, String> eventTypeLabels;
  final ValueChanged<int?> onBatchChanged;
  final ValueChanged<String?> onEventTypeChanged;
  final VoidCallback onPickDate;
  final VoidCallback onSubmit;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final isEditing = editingEvent != null;
    final hasBatches = batches.isNotEmpty;
    final hasSelectedBatch =
        selectedBatchId != null &&
        batches.any((loteId) => loteId.id == selectedBatchId);
    final effectiveBatchId = hasSelectedBatch
        ? selectedBatchId
        : (hasBatches ? batches.first.id : null);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                isEditing
                    ? 'Editar evento sanitario'
                    : 'Registrar evento sanitario',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              if (!hasBatches)
                const _InlineInfo(
                  icon: Icons.info_outline_rounded,
                  message: 'No hay lotes activos para registrar eventos.',
                )
              else
                CustomDropdown<int>(
                  key: ValueKey(effectiveBatchId),
                  label: 'Lote',
                  value: effectiveBatchId,
                  items: batches
                      .map(
                        (loteId) => DropdownMenuItem<int>(
                          value: loteId.id,
                          child: Text(loteId.codigo),
                        ),
                      )
                      .toList(),
                  onChanged: onBatchChanged,
                  validator: (value) =>
                      value == null ? 'Lote es obligatorio' : null,
                ),
              const SizedBox(height: 14),
              CustomTextField(
                label: 'Fecha',
                controller: dateController,
                readOnly: true,
                prefixIcon: Icons.date_range_rounded,
                onTap: onPickDate,
                validator: (value) =>
                    Validators.required(value, fieldName: 'Fecha'),
              ),
              const SizedBox(height: 14),
              CustomDropdown<String>(
                key: ValueKey(selectedEventType),
                label: 'Tipo de evento',
                value: selectedEventType,
                items: eventTypeLabels.entries
                    .map(
                      (entry) => DropdownMenuItem<String>(
                        value: entry.key,
                        child: Text(entry.value),
                      ),
                    )
                    .toList(),
                onChanged: onEventTypeChanged,
                validator: (value) =>
                    value == null ? 'Tipo es obligatorio' : null,
              ),
              const SizedBox(height: 14),
              CustomTextField(
                label: 'Descripcion',
                controller: descriptionController,
                prefixIcon: Icons.description_outlined,
                maxLines: 3,
                validator: (value) =>
                    Validators.required(value, fieldName: 'Descripcion'),
              ),
              const SizedBox(height: 14),
              CustomTextField(
                label: 'Responsable',
                controller: responsibleController,
                prefixIcon: Icons.badge_outlined,
                validator: (value) =>
                    Validators.required(value, fieldName: 'Responsable'),
              ),
              const SizedBox(height: 20),
              CustomButton(
                label: isEditing ? 'Editar' : 'Registrar',
                icon: isEditing ? Icons.save_rounded : Icons.add_rounded,
                onPressed: hasBatches ? onSubmit : null,
                isLoading: isSaving,
                fullWidth: true,
              ),
              const SizedBox(height: 10),
              CustomButton(
                label: 'Limpiar',
                icon: Icons.cleaning_services_rounded,
                variant: CustomButtonVariant.secondary,
                onPressed: onClear,
                fullWidth: true,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HealthEventsPanel extends StatelessWidget {
  const _HealthEventsPanel({
    required this.events,
    required this.searchController,
    required this.isLoading,
    required this.eventTypeLabels,
    required this.onRefresh,
    required this.onShowDetail,
    required this.onEdit,
    required this.onDelete,
  });

  final List<HealthEvent> events;
  final TextEditingController searchController;
  final bool isLoading;
  final Map<String, String> eventTypeLabels;
  final VoidCallback onRefresh;
  final ValueChanged<HealthEvent> onShowDetail;
  final ValueChanged<HealthEvent> onEdit;
  final ValueChanged<HealthEvent> onDelete;

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.sizeOf(context).width >= 1100;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Eventos sanitarios',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  onPressed: isLoading ? null : onRefresh,
                  tooltip: 'Recargar',
                  icon: const Icon(Icons.refresh_rounded),
                ),
                if (isLoading)
                  const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            CustomTextField(
              label: 'Buscar por lote, tipo, descripción o responsable',
              controller: searchController,
              prefixIcon: Icons.search_rounded,
            ),
            const SizedBox(height: 14),
            if (isLoading && events.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (events.isEmpty)
              const EmptyState(
                title: 'No hay eventos sanitarios para mostrar',
                message: 'Registra un evento para comenzar.',
                icon: Icons.vaccines_outlined,
              )
            else if (isDesktop)
              _HealthEventsTable(
                events: events,
                eventTypeLabels: eventTypeLabels,
                onShowDetail: onShowDetail,
                onEdit: onEdit,
                onDelete: onDelete,
              )
            else
              _HealthEventsCards(
                events: events,
                eventTypeLabels: eventTypeLabels,
                onShowDetail: onShowDetail,
                onEdit: onEdit,
                onDelete: onDelete,
              ),
          ],
        ),
      ),
    );
  }
}

class _HealthEventsTable extends StatelessWidget {
  const _HealthEventsTable({
    required this.events,
    required this.eventTypeLabels,
    required this.onShowDetail,
    required this.onEdit,
    required this.onDelete,
  });

  final List<HealthEvent> events;
  final Map<String, String> eventTypeLabels;
  final ValueChanged<HealthEvent> onShowDetail;
  final ValueChanged<HealthEvent> onEdit;
  final ValueChanged<HealthEvent> onDelete;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columns: const [
          DataColumn(label: Text('Lote')),
          DataColumn(label: Text('Fecha')),
          DataColumn(label: Text('Tipo')),
          DataColumn(label: Text('Responsable')),
          DataColumn(label: Text('Acciones')),
        ],
        rows: events.map((event) {
          return DataRow(
            cells: [
              DataCell(Text(event.loteCodigo)),
              DataCell(Text(Formatters.date(event.date))),
              DataCell(
                Text(eventTypeLabels[event.eventType] ?? event.eventType),
              ),
              DataCell(Text(event.responsible)),
              DataCell(
                Wrap(
                  spacing: 8,
                  children: [
                    IconButton(
                      tooltip: 'Detalle',
                      icon: const Icon(Icons.visibility_outlined),
                      onPressed: () => onShowDetail(event),
                    ),
                    IconButton(
                      tooltip: 'Editar',
                      icon: const Icon(Icons.edit_rounded),
                      onPressed: () => onEdit(event),
                    ),
                    IconButton(
                      tooltip: 'Eliminar',
                      icon: const Icon(Icons.delete_outline_rounded),
                      color: AppTheme.danger,
                      onPressed: () => onDelete(event),
                    ),
                  ],
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }
}

class _HealthEventsCards extends StatelessWidget {
  const _HealthEventsCards({
    required this.events,
    required this.eventTypeLabels,
    required this.onShowDetail,
    required this.onEdit,
    required this.onDelete,
  });

  final List<HealthEvent> events;
  final Map<String, String> eventTypeLabels;
  final ValueChanged<HealthEvent> onShowDetail;
  final ValueChanged<HealthEvent> onEdit;
  final ValueChanged<HealthEvent> onDelete;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: events.map((event) {
        return Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            border: Border.all(color: AppTheme.border),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                event.loteCodigo,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text('Fecha: ${Formatters.date(event.date)}'),
              Text(
                'Tipo: ${eventTypeLabels[event.eventType] ?? event.eventType}',
              ),
              Text('Responsable: ${event.responsible}'),
              Text('Descripcion: ${event.description}'),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  CustomButton(
                    label: 'Detalle',
                    icon: Icons.visibility_outlined,
                    variant: CustomButtonVariant.secondary,
                    onPressed: () => onShowDetail(event),
                  ),
                  CustomButton(
                    label: 'Editar',
                    icon: Icons.edit_rounded,
                    variant: CustomButtonVariant.secondary,
                    onPressed: () => onEdit(event),
                  ),
                  CustomButton(
                    label: 'Eliminar',
                    icon: Icons.delete_outline_rounded,
                    variant: CustomButtonVariant.danger,
                    onPressed: () => onDelete(event),
                  ),
                ],
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class _InlineInfo extends StatelessWidget {
  const _InlineInfo({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.softYellow.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppTheme.warmBrown),
          const SizedBox(width: 8),
          Expanded(child: Text(message)),
        ],
      ),
    );
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: RichText(
        text: TextSpan(
          style: Theme.of(context).textTheme.bodyMedium,
          children: [
            TextSpan(
              text: '$label: ',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            TextSpan(text: value),
          ],
        ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({
    required this.message,
    required this.onRetry,
    required this.onClose,
  });

  final String message;
  final VoidCallback onRetry;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.danger.withValues(alpha: 0.1),
        border: Border.all(color: AppTheme.danger.withValues(alpha: 0.25)),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, color: AppTheme.danger),
          const SizedBox(width: 12),
          Expanded(child: Text(message)),
          TextButton(onPressed: onRetry, child: const Text('Reintentar')),
          IconButton(
            onPressed: onClose,
            icon: const Icon(Icons.close_rounded),
            tooltip: 'Cerrar',
          ),
        ],
      ),
    );
  }
}
