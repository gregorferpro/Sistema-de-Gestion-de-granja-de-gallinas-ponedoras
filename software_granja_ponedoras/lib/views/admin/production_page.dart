import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/production_controller.dart';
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
import '../../models/daily_production.dart';
import '../../models/flock_batch.dart';

class ProductionPage extends StatefulWidget {
  const ProductionPage({
    this.rol = AppConstants.roleAdmin,
    this.selectedPath = '/admin/production',
    this.pageTitle = 'Producción',
    super.key,
  });

  final String rol;
  final String selectedPath;
  final String pageTitle;

  @override
  State<ProductionPage> createState() => _ProductionPageState();
}

class _ProductionPageState extends State<ProductionPage> {
  static const Map<String, String> _eggCategoryLabels = {
    'FIRST': 'Primera',
    'SECOND': 'Segunda',
    'THIRD': 'Tercera',
    'FOURTH': 'Cuarta',
    'FIFTH': 'Quinta',
    'CRACKED': 'Picado',
    'STAINED': 'Manchado',
    'EXTRA': 'Extra',
  };

  final _productionFormKey = GlobalKey<FormState>();
  final _dateController = TextEditingController();
  final _observationController = TextEditingController();
  final _quantityController = TextEditingController();
  final _searchController = TextEditingController();

  DailyProduction? _editingProduction;
  int? _selectedBatchId;
  DateTime? _selectedDate;
  String _selectedCategory = 'FIRST';

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() => setState(() {}));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ProductionController>().loadInitialData();
    });
  }

  @override
  void dispose() {
    _dateController.dispose();
    _observationController.dispose();
    _quantityController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      rol: widget.rol,
      selectedPath: widget.selectedPath,
      title: widget.pageTitle,
      child: Consumer<ProductionController>(
        builder: (context, productionController, _) {
          final filteredProductions = _filterProductions(
            productionController.productions,
          );

          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionTitle(
                  title: 'Producción diaria',
                  subtitle: 'Registro real de producción por lote y categoría.',
                ),
                if (productionController.errorMessage != null) ...[
                  const SizedBox(height: 16),
                  _ErrorBanner(
                    message: productionController.errorMessage!,
                    onRetry: productionController.refresh,
                    onClose: productionController.clearError,
                  ),
                ],
                const SizedBox(height: 16),
                _ProductionSummary(
                  totalProductions: productionController.productions.length,
                  activeBatches: productionController.activeBatches.length,
                ),
                const SizedBox(height: 18),
                CustomTextField(
                  label: 'Buscar por lote, observación o categoría',
                  controller: _searchController,
                  prefixIcon: Icons.search_rounded,
                ),
                const SizedBox(height: 20),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final isDesktop = constraints.maxWidth >= 1100;

                    if (isDesktop) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 420,
                            child: _ProductionForm(
                              formKey: _productionFormKey,
                              batches: productionController.activeBatches,
                              dateController: _dateController,
                              observationController: _observationController,
                              quantityController: _quantityController,
                              selectedBatchId: _selectedBatchId,
                              selectedCategory: _selectedCategory,
                              selectedDate: _selectedDate,
                              editingProduction: _editingProduction,
                              isSaving: productionController.isSaving,
                              onBatchChanged: _setBatch,
                              onCategoryChanged: _setCategory,
                              onPickDate: _pickDate,
                              onSubmit: () =>
                                  _submitProduction(productionController),
                              onClear: _clearProductionForm,
                            ),
                          ),
                          const SizedBox(width: 18),
                          Expanded(
                            child: _ProductionsPanel(
                              productions: filteredProductions,
                              isLoading: productionController.isLoading,
                              categoryLabels: _eggCategoryLabels,
                              onRefresh: productionController.refresh,
                              onShowDetail: _showProductionDetail,
                              onEdit: _startEditProduction,
                              onDelete: (production) => _deleteProduction(
                                productionController,
                                production,
                              ),
                            ),
                          ),
                        ],
                      );
                    }

                    return Column(
                      children: [
                        _ProductionForm(
                          formKey: _productionFormKey,
                          batches: productionController.activeBatches,
                          dateController: _dateController,
                          observationController: _observationController,
                          quantityController: _quantityController,
                          selectedBatchId: _selectedBatchId,
                          selectedCategory: _selectedCategory,
                          selectedDate: _selectedDate,
                          editingProduction: _editingProduction,
                          isSaving: productionController.isSaving,
                          onBatchChanged: _setBatch,
                          onCategoryChanged: _setCategory,
                          onPickDate: _pickDate,
                          onSubmit: () =>
                              _submitProduction(productionController),
                          onClear: _clearProductionForm,
                        ),
                        const SizedBox(height: 16),
                        _ProductionsPanel(
                          productions: filteredProductions,
                          isLoading: productionController.isLoading,
                          categoryLabels: _eggCategoryLabels,
                          onRefresh: productionController.refresh,
                          onShowDetail: _showProductionDetail,
                          onEdit: _startEditProduction,
                          onDelete: (production) => _deleteProduction(
                            productionController,
                            production,
                          ),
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

  List<DailyProduction> _filterProductions(List<DailyProduction> productions) {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) return productions;

    return productions.where((item) {
      final matchesHeader =
          item.loteCodigo.toLowerCase().contains(query) ||
          item.observation.toLowerCase().contains(query) ||
          Formatters.date(item.date).contains(query);

      final matchesDetail = item.detalles.any((detail) {
        final categoriaHuevoLabel = _categoryLabel(detail.categoriaHuevo).toLowerCase();
        return detail.categoriaHuevo.toLowerCase().contains(query) ||
            categoriaHuevoLabel.contains(query);
      });

      return matchesHeader || matchesDetail;
    }).toList();
  }

  Future<void> _submitProduction(
    ProductionController productionController,
  ) async {
    if (!_productionFormKey.currentState!.validate()) return;

    final loteId =
        _selectedBatchId ??
        (productionController.activeBatches.isNotEmpty
            ? productionController.activeBatches.first.id
            : null);

    if (loteId == null) {
      _showMessage('No hay lotes activos disponibles', isError: true);
      return;
    }

    if (_selectedDate == null) {
      _showMessage('La fecha es obligatoria', isError: true);
      return;
    }

    final editing = _editingProduction;
    final success = editing == null
        ? await productionController.createProduction(
            loteId: loteId,
            date: _selectedDate!,
            observation: _observationController.text.trim(),
            categoriaHuevo: _selectedCategory,
            quantity: int.parse(_quantityController.text.trim()),
          )
        : await productionController.updateProduction(
            editing.copyWith(
              loteId: loteId,
              date: _selectedDate,
              observation: _observationController.text.trim(),
            ),
          );

    if (!mounted) return;
    if (success) {
      _showMessage(
        editing == null
            ? 'Producción registrada correctamente'
            : 'Producción actualizada correctamente',
      );
      _clearProductionForm();
      return;
    }

    _showMessage(
      productionController.errorMessage ?? 'No se pudo guardar la producción',
      isError: true,
    );
  }

  void _startEditProduction(DailyProduction production) {
    setState(() {
      _editingProduction = production;
      _selectedBatchId = production.loteId;
      _selectedDate = production.date;
      _dateController.text = Formatters.date(production.date);
      _observationController.text = production.observation;
      _selectedCategory = production.detalles.isEmpty
          ? 'FIRST'
          : production.detalles.first.categoriaHuevo;
      _quantityController.text = production.detalles.isEmpty
          ? ''
          : production.detalles.first.quantity.toString();
    });
  }

  Future<void> _deleteProduction(
    ProductionController productionController,
    DailyProduction production,
  ) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Eliminar producción',
      message:
          'Deseas eliminar la producción del lote ${production.loteCodigo}?',
      confirmLabel: 'Eliminar',
    );

    if (!confirmed) return;

    final success = await productionController.deleteProduction(production.id);
    if (!mounted) return;

    if (success) {
      if (_editingProduction?.id == production.id) _clearProductionForm();
      _showMessage('Producción eliminada correctamente');
      return;
    }

    _showMessage(
      productionController.errorMessage ?? 'No se pudo eliminar la producción',
      isError: true,
    );
  }

  Future<void> _pickDate() async {
    final initialDate = _selectedDate ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      locale: const Locale('es', 'BO'),
    );

    if (picked == null) return;
    setState(() {
      _selectedDate = picked;
      _dateController.text = Formatters.date(picked);
    });
  }

  void _setBatch(int? value) {
    setState(() => _selectedBatchId = value);
  }

  void _setCategory(String? value) {
    if (value == null) return;
    setState(() => _selectedCategory = value);
  }

  void _showProductionDetail(DailyProduction production) {
    showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Detalle de producción'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _DetailLine(label: 'Lote', value: production.loteCodigo),
                _DetailLine(
                  label: 'Fecha',
                  value: Formatters.date(production.date),
                ),
                _DetailLine(
                  label: 'Stock anterior',
                  value: production.stockAnterior.toString(),
                ),
                _DetailLine(
                  label: 'Stock actual',
                  value: production.stockActual.toString(),
                ),
                _DetailLine(
                  label: 'Total producido',
                  value: production.totalQuantity.toString(),
                ),
                _DetailLine(
                  label: 'Observacion',
                  value: production.observation.isEmpty
                      ? '-'
                      : production.observation,
                ),
                const SizedBox(height: 10),
                Text(
                  'Categorias',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                if (production.detalles.isEmpty)
                  const Text('-')
                else
                  ...production.detalles.map(
                    (detail) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        '${_categoryLabel(detail.categoriaHuevo)}: ${detail.quantity}',
                      ),
                    ),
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

  void _clearProductionForm() {
    setState(() {
      _editingProduction = null;
      _selectedDate = null;
      _selectedCategory = 'FIRST';
      _dateController.clear();
      _observationController.clear();
      _quantityController.clear();
    });
  }

  String _categoryLabel(String value) {
    return _eggCategoryLabels[value] ?? value;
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

class _ProductionSummary extends StatelessWidget {
  const _ProductionSummary({
    required this.totalProductions,
    required this.activeBatches,
  });

  final int totalProductions;
  final int activeBatches;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        _SummaryCard(
          label: 'Producciónes',
          value: totalProductions.toString(),
          icon: Icons.egg_alt_rounded,
        ),
        _SummaryCard(
          label: 'Lotes activos',
          value: activeBatches.toString(),
          icon: Icons.view_module_rounded,
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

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

class _ProductionForm extends StatelessWidget {
  const _ProductionForm({
    required this.formKey,
    required this.batches,
    required this.dateController,
    required this.observationController,
    required this.quantityController,
    required this.selectedBatchId,
    required this.selectedCategory,
    required this.selectedDate,
    required this.editingProduction,
    required this.isSaving,
    required this.onBatchChanged,
    required this.onCategoryChanged,
    required this.onPickDate,
    required this.onSubmit,
    required this.onClear,
  });

  final GlobalKey<FormState> formKey;
  final List<FlockBatch> batches;
  final TextEditingController dateController;
  final TextEditingController observationController;
  final TextEditingController quantityController;
  final int? selectedBatchId;
  final String selectedCategory;
  final DateTime? selectedDate;
  final DailyProduction? editingProduction;
  final bool isSaving;
  final ValueChanged<int?> onBatchChanged;
  final ValueChanged<String?> onCategoryChanged;
  final VoidCallback onPickDate;
  final VoidCallback onSubmit;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final isEditing = editingProduction != null;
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
                isEditing ? 'Editar producción' : 'Registrar producción',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              if (!hasBatches)
                const _InlineInfo(
                  icon: Icons.info_outline_rounded,
                  message:
                      'No hay lotes activos. Registra un lote activo primero.',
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
                          child: Text(
                            '${loteId.codigo} (${loteId.cantidadActual}/${loteId.cantidadInicial})',
                          ),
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
              CustomTextField(
                label: 'Observacion',
                controller: observationController,
                maxLines: 2,
                prefixIcon: Icons.notes_rounded,
              ),
              const SizedBox(height: 14),
              if (!isEditing) ...[
                CustomDropdown<String>(
                  key: ValueKey(selectedCategory),
                  label: 'Categoria principal',
                  value: selectedCategory,
                  items: AppConstants.eggCategories
                      .map(
                        (categoria) => DropdownMenuItem<String>(
                          value: categoria,
                          child: Text(_categoryLabel(categoria)),
                        ),
                      )
                      .toList(),
                  onChanged: onCategoryChanged,
                  validator: (value) =>
                      value == null ? 'Categoria es obligatoria' : null,
                ),
                const SizedBox(height: 14),
                CustomTextField(
                  label: 'Cantidad',
                  controller: quantityController,
                  keyboardType: TextInputType.number,
                  prefixIcon: Icons.pin_outlined,
                  validator: (value) =>
                      Validators.positiveNumber(value, fieldName: 'Cantidad'),
                ),
              ] else
                const _InlineInfo(
                  icon: Icons.sync_alt_rounded,
                  message:
                      'Para cambiar categoría o cantidad, elimina el registro y vuelve a crearlo.',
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

  String _categoryLabel(String value) {
    return switch (value) {
      'FIRST' => 'Primera',
      'SECOND' => 'Segunda',
      'THIRD' => 'Tercera',
      'FOURTH' => 'Cuarta',
      'FIFTH' => 'Quinta',
      'CRACKED' => 'Picado',
      'STAINED' => 'Manchado',
      'EXTRA' => 'Extra',
      _ => value,
    };
  }
}

class _ProductionsPanel extends StatelessWidget {
  const _ProductionsPanel({
    required this.productions,
    required this.isLoading,
    required this.categoryLabels,
    required this.onRefresh,
    required this.onShowDetail,
    required this.onEdit,
    required this.onDelete,
  });

  final List<DailyProduction> productions;
  final bool isLoading;
  final Map<String, String> categoryLabels;
  final VoidCallback onRefresh;
  final ValueChanged<DailyProduction> onShowDetail;
  final ValueChanged<DailyProduction> onEdit;
  final ValueChanged<DailyProduction> onDelete;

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
                    'Producciónes registradas',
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
            if (isLoading && productions.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (productions.isEmpty)
              const EmptyState(
                title: 'No hay producción registrada',
                message: 'Registra una producción para comenzar.',
                icon: Icons.egg_outlined,
              )
            else if (isDesktop)
              _ProductionsTable(
                productions: productions,
                onShowDetail: onShowDetail,
                onEdit: onEdit,
                onDelete: onDelete,
              )
            else
              _ProductionsCards(
                productions: productions,
                categoryLabels: categoryLabels,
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

class _ProductionsTable extends StatelessWidget {
  const _ProductionsTable({
    required this.productions,
    required this.onShowDetail,
    required this.onEdit,
    required this.onDelete,
  });

  final List<DailyProduction> productions;
  final ValueChanged<DailyProduction> onShowDetail;
  final ValueChanged<DailyProduction> onEdit;
  final ValueChanged<DailyProduction> onDelete;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columns: const [
          DataColumn(label: Text('Lote')),
          DataColumn(label: Text('Fecha')),
          DataColumn(label: Text('Total')),
          DataColumn(label: Text('Stock ant./act.')),
          DataColumn(label: Text('Observacion')),
          DataColumn(label: Text('Acciones')),
        ],
        rows: productions.map((production) {
          return DataRow(
            cells: [
              DataCell(Text(production.loteCodigo)),
              DataCell(Text(Formatters.date(production.date))),
              DataCell(Text(production.totalQuantity.toString())),
              DataCell(
                Text('${production.stockAnterior}/${production.stockActual}'),
              ),
              DataCell(
                Text(
                  production.observation.isEmpty ? '-' : production.observation,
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
                      onPressed: () => onShowDetail(production),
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
                      onPressed: () => onEdit(production),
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
                      onPressed: () => onDelete(production),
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

class _ProductionsCards extends StatelessWidget {
  const _ProductionsCards({
    required this.productions,
    required this.categoryLabels,
    required this.onShowDetail,
    required this.onEdit,
    required this.onDelete,
  });

  final List<DailyProduction> productions;
  final Map<String, String> categoryLabels;
  final ValueChanged<DailyProduction> onShowDetail;
  final ValueChanged<DailyProduction> onEdit;
  final ValueChanged<DailyProduction> onDelete;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: productions.map((production) {
        final detailSummary = production.detalles
            .map(
              (item) =>
                  '${categoryLabels[item.categoriaHuevo] ?? item.categoriaHuevo}: ${item.quantity}',
            )
            .join(' | ');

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
                production.loteCodigo,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text('Fecha: ${Formatters.date(production.date)}'),
              Text('Total: ${production.totalQuantity}'),
              Text(
                'Stock: ${production.stockAnterior}/${production.stockActual}',
              ),
              if (detailSummary.isNotEmpty) Text(detailSummary),
              if (production.observation.isNotEmpty)
                Text('Obs: ${production.observation}'),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  CustomButton(
                    label: 'Detalle',
                    icon: Icons.visibility_outlined,
                    variant: CustomButtonVariant.secondary,
                    onPressed: () => onShowDetail(production),
                  ),
                  CustomButton(
                    label: 'Editar',
                    icon: Icons.edit_rounded,
                    variant: CustomButtonVariant.secondary,
                    onPressed: () => onEdit(production),
                  ),
                  CustomButton(
                    label: 'Eliminar',
                    icon: Icons.delete_outline_rounded,
                    variant: CustomButtonVariant.danger,
                    onPressed: () => onDelete(production),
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

