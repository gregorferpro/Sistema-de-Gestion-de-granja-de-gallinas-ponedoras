import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/batches_controller.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../core/widgets/custom_button.dart';
import '../../core/widgets/custom_date_picker_field.dart';
import '../../core/widgets/custom_dropdown.dart';
import '../../core/widgets/custom_text_field.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/section_title.dart';
import '../../models/flock_batch.dart';

class BatchesPage extends StatefulWidget {
  const BatchesPage({super.key});

  @override
  State<BatchesPage> createState() => _BatchesPageState();
}

class _BatchesPageState extends State<BatchesPage> {
  static const Map<String, String> _stageLabels = {
    'DEVELOPMENT': 'Desarrollo',
    'PRODUCTION': 'Producción',
  };

  static const Map<String, String> _statusLabels = {
    'ACTIVE': 'Activo',
    'PAUSED': 'En pausa',
    'FINISHED': 'Finalizado',
  };

  final _formKey = GlobalKey<FormState>();
  final _codeController = TextEditingController();
  final _initialQuantityController = TextEditingController();
  final _currentQuantityController = TextEditingController();
  final _searchController = TextEditingController();

  FlockBatch? _editingBatch;
  DateTime? _startDate;
  DateTime? _endDate;
  String _selectedStage = 'DEVELOPMENT';
  String _selectedStatus = 'ACTIVE';

  String _stageFilterValue = 'ALL';
  String _statusFilterValue = 'ALL';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<BatchesController>().loadBatches();
    });
  }

  @override
  void dispose() {
    _codeController.dispose();
    _initialQuantityController.dispose();
    _currentQuantityController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      rol: AppConstants.roleAdmin,
      selectedPath: '/admin/batches',
      title: 'Lotes',
      child: Consumer<BatchesController>(
        builder: (context, batchesController, _) {
          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionTitle(
                  title: 'Gestión de lotes',
                  subtitle:
                      'Registro y seguimiento de lotes activos, pausados y finalizados.',
                ),
                if (batchesController.errorMessage != null) ...[
                  const SizedBox(height: 16),
                  _ErrorBanner(
                    message: batchesController.errorMessage!,
                    onRetry: batchesController.refresh,
                    onClose: batchesController.clearError,
                  ),
                ],
                const SizedBox(height: 24),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final isDesktop = constraints.maxWidth >= 1080;

                    if (isDesktop) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 430,
                            child: _BatchForm(
                              formKey: _formKey,
                              codeController: _codeController,
                              fechaInicio: _startDate,
                              fechaFin: _endDate,
                              initialQuantityController:
                                  _initialQuantityController,
                              currentQuantityController:
                                  _currentQuantityController,
                              selectedStage: _selectedStage,
                              selectedStatus: _selectedStatus,
                              stageLabels: _stageLabels,
                              statusLabels: _statusLabels,
                              editingBatch: _editingBatch,
                              isSaving: batchesController.isSaving,
                              onStageChanged: _setStage,
                              onStatusChanged: _setStatus,
                              onStartDateChanged: _setStartDate,
                              onEndDateChanged: _setEndDate,
                              onSubmit: () => _submit(batchesController),
                              onClear: _clearForm,
                            ),
                          ),
                          const SizedBox(width: 18),
                          Expanded(
                            child: _BatchesPanel(
                              batches: batchesController.batches,
                              searchController: _searchController,
                              stageFilterValue: _stageFilterValue,
                              statusFilterValue: _statusFilterValue,
                              stageLabels: _stageLabels,
                              statusLabels: _statusLabels,
                              isLoading: batchesController.isLoading,
                              isDesktop: true,
                              onStageFilterChanged: _setStageFilterValue,
                              onStatusFilterChanged: _setStatusFilterValue,
                              onApplyFilters: () =>
                                  _applyFilters(batchesController),
                              onClearFilters: () =>
                                  _clearFilters(batchesController),
                              onRefresh: batchesController.refresh,
                              onShowDetail: _showBatchDetails,
                              onEdit: _startEdit,
                              onDelete: (loteId) =>
                                  _deleteBatch(batchesController, loteId),
                            ),
                          ),
                        ],
                      );
                    }

                    return Column(
                      children: [
                        _BatchForm(
                          formKey: _formKey,
                          codeController: _codeController,
                          fechaInicio: _startDate,
                          fechaFin: _endDate,
                          initialQuantityController: _initialQuantityController,
                          currentQuantityController: _currentQuantityController,
                          selectedStage: _selectedStage,
                          selectedStatus: _selectedStatus,
                          stageLabels: _stageLabels,
                          statusLabels: _statusLabels,
                          editingBatch: _editingBatch,
                          isSaving: batchesController.isSaving,
                          onStageChanged: _setStage,
                          onStatusChanged: _setStatus,
                          onStartDateChanged: _setStartDate,
                          onEndDateChanged: _setEndDate,
                          onSubmit: () => _submit(batchesController),
                          onClear: _clearForm,
                        ),
                        const SizedBox(height: 18),
                        _BatchesPanel(
                          batches: batchesController.batches,
                          searchController: _searchController,
                          stageFilterValue: _stageFilterValue,
                          statusFilterValue: _statusFilterValue,
                          stageLabels: _stageLabels,
                          statusLabels: _statusLabels,
                          isLoading: batchesController.isLoading,
                          isDesktop: false,
                          onStageFilterChanged: _setStageFilterValue,
                          onStatusFilterChanged: _setStatusFilterValue,
                          onApplyFilters: () =>
                              _applyFilters(batchesController),
                          onClearFilters: () =>
                              _clearFilters(batchesController),
                          onRefresh: batchesController.refresh,
                          onShowDetail: _showBatchDetails,
                          onEdit: _startEdit,
                          onDelete: (loteId) =>
                              _deleteBatch(batchesController, loteId),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _submit(BatchesController batchesController) async {
    if (!_formKey.currentState!.validate()) return;
    if (_startDate == null) {
      _showMessage('La fecha de inicio es obligatoria', isError: true);
      return;
    }

    final cantidadInicial = int.parse(_initialQuantityController.text.trim());
    final cantidadActual = int.parse(_currentQuantityController.text.trim());

    if (cantidadActual > cantidadInicial) {
      _showMessage(
        'La cantidad actual no puede ser mayor a la inicial',
        isError: true,
      );
      return;
    }

    final editingBatch = _editingBatch;

    final success = editingBatch == null
        ? await batchesController.createBatch(
            codigo: _codeController.text.trim(),
            fechaInicio: _startDate!,
            fechaFin: _endDate,
            cantidadInicial: cantidadInicial,
            cantidadActual: cantidadActual,
            stage: _selectedStage,
            estado: _selectedStatus,
          )
        : await batchesController.updateBatch(
            editingBatch.copyWith(
              codigo: _codeController.text.trim(),
              fechaInicio: _startDate,
              fechaFin: _endDate,
              cantidadInicial: cantidadInicial,
              cantidadActual: cantidadActual,
              stage: _selectedStage,
              estado: _selectedStatus,
              mortalidad: cantidadInicial > cantidadActual
                  ? cantidadInicial - cantidadActual
                  : 0,
            ),
          );

    if (!mounted) return;

    if (success) {
      _showMessage(
        editingBatch == null
            ? 'Lote registrado correctamente'
            : 'Lote actualizado correctamente',
      );
      _clearForm();
      return;
    }

    _showMessage(
      batchesController.errorMessage ?? 'No se pudo guardar el lote',
      isError: true,
    );
  }

  void _startEdit(FlockBatch loteId) {
    setState(() {
      _editingBatch = loteId;
      _codeController.text = loteId.codigo;
      _startDate = loteId.fechaInicio;
      _endDate = loteId.fechaFin;
      _initialQuantityController.text = loteId.cantidadInicial.toString();
      _currentQuantityController.text = loteId.cantidadActual.toString();
      _selectedStage = loteId.stage;
      _selectedStatus = loteId.estado;
    });
  }

  Future<void> _deleteBatch(
    BatchesController batchesController,
    FlockBatch loteId,
  ) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Eliminar lote',
      message: '¿Deseas eliminar el lote ${loteId.codigo}?',
      confirmLabel: 'Eliminar',
    );

    if (!confirmed) return;

    final success = await batchesController.deleteBatch(loteId.id);
    if (!mounted) return;

    if (success) {
      if (_editingBatch?.id == loteId.id) _clearForm();
      _showMessage('Lote eliminado correctamente');
      return;
    }

    _showMessage(
      batchesController.errorMessage ?? 'No se pudo eliminar el lote',
      isError: true,
    );
  }

  Future<void> _applyFilters(BatchesController batchesController) {
    final stage = _stageFilterValue == 'ALL' ? '' : _stageFilterValue;
    final estado = _statusFilterValue == 'ALL' ? '' : _statusFilterValue;

    return batchesController.loadBatches(
      search: _searchController.text.trim(),
      stage: stage,
      estado: estado,
    );
  }

  Future<void> _clearFilters(BatchesController batchesController) {
    setState(() {
      _searchController.clear();
      _stageFilterValue = 'ALL';
      _statusFilterValue = 'ALL';
    });
    return batchesController.loadBatches();
  }

  void _setStartDate(DateTime? date) {
    setState(() {
      _startDate = date;
      if (_endDate != null && date != null && _endDate!.isBefore(date)) {
        _endDate = date;
      }
    });
  }

  void _setEndDate(DateTime? date) {
    setState(() => _endDate = date);
  }

  void _showBatchDetails(FlockBatch loteId) {
    showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Detalle del lote'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _DetailLine(label: 'Código', value: loteId.codigo),
              _DetailLine(label: 'Inicio', value: _formatDate(loteId.fechaInicio)),
              _DetailLine(
                label: 'Fin',
                value: loteId.fechaFin == null
                    ? '-'
                    : _formatDate(loteId.fechaFin!),
              ),
              _DetailLine(
                label: 'Cantidad inicial',
                value: loteId.cantidadInicial.toString(),
              ),
              _DetailLine(
                label: 'Cantidad actual',
                value: loteId.cantidadActual.toString(),
              ),
              _DetailLine(
                label: 'Mortalidad',
                value: loteId.mortalidad.toString(),
              ),
              _DetailLine(
                label: 'Etapa',
                value: _stageLabels[loteId.stage] ?? loteId.stage,
              ),
              _DetailLine(
                label: 'Estado',
                value: _statusLabels[loteId.estado] ?? loteId.estado,
              ),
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

  void _setStage(String? stage) {
    if (stage == null) return;
    setState(() => _selectedStage = stage);
  }

  void _setStatus(String? estado) {
    if (estado == null) return;
    setState(() => _selectedStatus = estado);
  }

  void _setStageFilterValue(String? value) {
    if (value == null) return;
    setState(() => _stageFilterValue = value);
  }

  void _setStatusFilterValue(String? value) {
    if (value == null) return;
    setState(() => _statusFilterValue = value);
  }

  void _clearForm() {
    setState(() {
      _editingBatch = null;
      _startDate = null;
      _endDate = null;
      _selectedStage = 'DEVELOPMENT';
      _selectedStatus = 'ACTIVE';
      _codeController.clear();
      _initialQuantityController.clear();
      _currentQuantityController.clear();
    });
  }

  String _formatDate(DateTime value) {
    return Formatters.date(value);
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

class _BatchForm extends StatelessWidget {
  const _BatchForm({
    required this.formKey,
    required this.codeController,
    required this.fechaInicio,
    required this.fechaFin,
    required this.initialQuantityController,
    required this.currentQuantityController,
    required this.selectedStage,
    required this.selectedStatus,
    required this.stageLabels,
    required this.statusLabels,
    required this.editingBatch,
    required this.isSaving,
    required this.onStageChanged,
    required this.onStatusChanged,
    required this.onStartDateChanged,
    required this.onEndDateChanged,
    required this.onSubmit,
    required this.onClear,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController codeController;
  final DateTime? fechaInicio;
  final DateTime? fechaFin;
  final TextEditingController initialQuantityController;
  final TextEditingController currentQuantityController;
  final String selectedStage;
  final String selectedStatus;
  final Map<String, String> stageLabels;
  final Map<String, String> statusLabels;
  final FlockBatch? editingBatch;
  final bool isSaving;
  final ValueChanged<String?> onStageChanged;
  final ValueChanged<String?> onStatusChanged;
  final ValueChanged<DateTime?> onStartDateChanged;
  final ValueChanged<DateTime?> onEndDateChanged;
  final VoidCallback onSubmit;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final isEditing = editingBatch != null;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                isEditing ? 'Editar lote' : 'Registrar lote',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              CustomTextField(
                label: 'Código de lote',
                controller: codeController,
                prefixIcon: Icons.tag_rounded,
                validator: (value) =>
                    Validators.required(value, fieldName: 'Código'),
              ),
              const SizedBox(height: 14),
              CustomDatePickerField(
                label: 'Fecha de inicio',
                value: fechaInicio,
                onChanged: onStartDateChanged,
                firstDate: DateTime(2020),
                lastDate: DateTime(2100),
                required: true,
                prefixIcon: Icons.date_range_rounded,
              ),
              const SizedBox(height: 14),
              CustomDatePickerField(
                label: 'Fecha de fin (opcional)',
                value: fechaFin,
                onChanged: onEndDateChanged,
                firstDate: fechaInicio ?? DateTime(2020),
                lastDate: DateTime(2100),
                clearable: true,
                prefixIcon: Icons.event_available_rounded,
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: CustomTextField(
                      label: 'Cantidad inicial',
                      controller: initialQuantityController,
                      keyboardType: TextInputType.number,
                      prefixIcon: Icons.numbers_rounded,
                      validator: _initialQuantityValidator,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: CustomTextField(
                      label: 'Cantidad actual',
                      controller: currentQuantityController,
                      keyboardType: TextInputType.number,
                      prefixIcon: Icons.egg_rounded,
                      validator: _currentQuantityValidator,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              CustomDropdown<String>(
                key: ValueKey(selectedStage),
                label: 'Etapa',
                value: selectedStage,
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
              const SizedBox(height: 14),
              CustomDropdown<String>(
                key: ValueKey(selectedStatus),
                label: 'Estado',
                value: selectedStatus,
                items: statusLabels.entries
                    .map(
                      (entry) => DropdownMenuItem<String>(
                        value: entry.key,
                        child: Text(entry.value),
                      ),
                    )
                    .toList(),
                onChanged: onStatusChanged,
                validator: (value) =>
                    value == null ? 'Estado es obligatorio' : null,
              ),
              const SizedBox(height: 20),
              CustomButton(
                label: isEditing ? 'Editar' : 'Registrar',
                icon: isEditing ? Icons.save_rounded : Icons.add_rounded,
                onPressed: onSubmit,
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

  String? _currentQuantityValidator(String? value) {
    final requiredError = Validators.required(
      value,
      fieldName: 'Cantidad actual',
    );
    if (requiredError != null) return requiredError;

    final amount = int.tryParse(value!.trim());
    if (amount == null || amount < 0) {
      return 'Cantidad actual debe ser 0 o mayor';
    }
    return null;
  }

  String? _initialQuantityValidator(String? value) {
    final requiredError = Validators.required(
      value,
      fieldName: 'Cantidad inicial',
    );
    if (requiredError != null) return requiredError;

    final amount = int.tryParse(value!.trim());
    if (amount == null || amount <= 0) {
      return 'Cantidad inicial debe ser un entero mayor a 0';
    }
    return null;
  }
}

class _BatchesPanel extends StatelessWidget {
  const _BatchesPanel({
    required this.batches,
    required this.searchController,
    required this.stageFilterValue,
    required this.statusFilterValue,
    required this.stageLabels,
    required this.statusLabels,
    required this.isLoading,
    required this.isDesktop,
    required this.onStageFilterChanged,
    required this.onStatusFilterChanged,
    required this.onApplyFilters,
    required this.onClearFilters,
    required this.onRefresh,
    required this.onShowDetail,
    required this.onEdit,
    required this.onDelete,
  });

  final List<FlockBatch> batches;
  final TextEditingController searchController;
  final String stageFilterValue;
  final String statusFilterValue;
  final Map<String, String> stageLabels;
  final Map<String, String> statusLabels;
  final bool isLoading;
  final bool isDesktop;
  final ValueChanged<String?> onStageFilterChanged;
  final ValueChanged<String?> onStatusFilterChanged;
  final VoidCallback onApplyFilters;
  final VoidCallback onClearFilters;
  final VoidCallback onRefresh;
  final ValueChanged<FlockBatch> onShowDetail;
  final ValueChanged<FlockBatch> onEdit;
  final ValueChanged<FlockBatch> onDelete;

  @override
  Widget build(BuildContext context) {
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
                    'Lotes registrados',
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
            const SizedBox(height: 16),
            CustomTextField(
              label: 'Buscar por codigo',
              controller: searchController,
              prefixIcon: Icons.search_rounded,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.end,
              children: [
                SizedBox(
                  width: 220,
                  child: CustomDropdown<String>(
                    key: ValueKey(stageFilterValue),
                    label: 'Etapa',
                    value: stageFilterValue,
                    items: [
                      const DropdownMenuItem(
                        value: 'ALL',
                        child: Text('Todas'),
                      ),
                      ...stageLabels.entries.map(
                        (entry) => DropdownMenuItem(
                          value: entry.key,
                          child: Text(entry.value),
                        ),
                      ),
                    ],
                    onChanged: onStageFilterChanged,
                  ),
                ),
                SizedBox(
                  width: 220,
                  child: CustomDropdown<String>(
                    key: ValueKey(statusFilterValue),
                    label: 'Estado',
                    value: statusFilterValue,
                    items: [
                      const DropdownMenuItem(
                        value: 'ALL',
                        child: Text('Todos'),
                      ),
                      ...statusLabels.entries.map(
                        (entry) => DropdownMenuItem(
                          value: entry.key,
                          child: Text(entry.value),
                        ),
                      ),
                    ],
                    onChanged: onStatusFilterChanged,
                  ),
                ),
                CustomButton(
                  label: 'Filtrar',
                  icon: Icons.filter_alt_rounded,
                  variant: CustomButtonVariant.secondary,
                  onPressed: onApplyFilters,
                ),
                CustomButton(
                  label: 'Limpiar',
                  icon: Icons.clear_all_rounded,
                  variant: CustomButtonVariant.secondary,
                  onPressed: onClearFilters,
                ),
              ],
            ),
            const SizedBox(height: 18),
            if (isLoading && batches.isEmpty)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (batches.isEmpty)
              const EmptyState(
                title: 'No hay lotes para mostrar',
                message: 'Registra un lote o ajusta los filtros.',
                icon: Icons.view_module_outlined,
              )
            else if (isDesktop)
              _BatchesTable(
                batches: batches,
                stageLabels: stageLabels,
                statusLabels: statusLabels,
                onShowDetail: onShowDetail,
                onEdit: onEdit,
                onDelete: onDelete,
              )
            else
              _BatchesCards(
                batches: batches,
                stageLabels: stageLabels,
                statusLabels: statusLabels,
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

class _BatchesTable extends StatelessWidget {
  const _BatchesTable({
    required this.batches,
    required this.stageLabels,
    required this.statusLabels,
    required this.onShowDetail,
    required this.onEdit,
    required this.onDelete,
  });

  final List<FlockBatch> batches;
  final Map<String, String> stageLabels;
  final Map<String, String> statusLabels;
  final ValueChanged<FlockBatch> onShowDetail;
  final ValueChanged<FlockBatch> onEdit;
  final ValueChanged<FlockBatch> onDelete;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columns: const [
          DataColumn(label: Text('Código')),
          DataColumn(label: Text('Inicio')),
          DataColumn(label: Text('Cantidades')),
          DataColumn(label: Text('Etapa')),
          DataColumn(label: Text('Estado')),
          DataColumn(label: Text('Acciones')),
        ],
        rows: batches.map((loteId) {
          return DataRow(
            cells: [
              DataCell(Text(loteId.codigo)),
              DataCell(Text(Formatters.date(loteId.fechaInicio))),
              DataCell(
                Text('${loteId.cantidadActual}/${loteId.cantidadInicial}'),
              ),
              DataCell(Text(stageLabels[loteId.stage] ?? loteId.stage)),
              DataCell(Text(statusLabels[loteId.estado] ?? loteId.estado)),
              DataCell(
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Ver detalle',
                      visualDensity: VisualDensity.compact,
                      constraints: const BoxConstraints.tightFor(
                        width: 34,
                        height: 34,
                      ),
                      onPressed: () => onShowDetail(loteId),
                      icon: const Icon(Icons.visibility_outlined, size: 20),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      tooltip: 'Editar',
                      visualDensity: VisualDensity.compact,
                      constraints: const BoxConstraints.tightFor(
                        width: 34,
                        height: 34,
                      ),
                      onPressed: () => onEdit(loteId),
                      icon: const Icon(Icons.edit_rounded, size: 20),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      tooltip: 'Eliminar',
                      visualDensity: VisualDensity.compact,
                      constraints: const BoxConstraints.tightFor(
                        width: 34,
                        height: 34,
                      ),
                      onPressed: () => onDelete(loteId),
                      icon: const Icon(Icons.delete_outline_rounded, size: 20),
                      color: AppTheme.danger,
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

class _BatchesCards extends StatelessWidget {
  const _BatchesCards({
    required this.batches,
    required this.stageLabels,
    required this.statusLabels,
    required this.onShowDetail,
    required this.onEdit,
    required this.onDelete,
  });

  final List<FlockBatch> batches;
  final Map<String, String> stageLabels;
  final Map<String, String> statusLabels;
  final ValueChanged<FlockBatch> onShowDetail;
  final ValueChanged<FlockBatch> onEdit;
  final ValueChanged<FlockBatch> onDelete;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: batches.map((loteId) {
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
              Text(loteId.codigo, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Text('Inicio: ${Formatters.date(loteId.fechaInicio)}'),
              Text('Etapa: ${stageLabels[loteId.stage] ?? loteId.stage}'),
              Text('Estado: ${statusLabels[loteId.estado] ?? loteId.estado}'),
              Text(
                'Cantidad: ${loteId.cantidadActual}/${loteId.cantidadInicial}',
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  CustomButton(
                    label: 'Detalle',
                    icon: Icons.visibility_outlined,
                    variant: CustomButtonVariant.secondary,
                    onPressed: () => onShowDetail(loteId),
                  ),
                  CustomButton(
                    label: 'Editar',
                    icon: Icons.edit_rounded,
                    variant: CustomButtonVariant.secondary,
                    onPressed: () => onEdit(loteId),
                  ),
                  CustomButton(
                    label: 'Eliminar',
                    icon: Icons.delete_outline_rounded,
                    variant: CustomButtonVariant.danger,
                    onPressed: () => onDelete(loteId),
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
            TextSpan(text: value.isEmpty ? '-' : value),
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

