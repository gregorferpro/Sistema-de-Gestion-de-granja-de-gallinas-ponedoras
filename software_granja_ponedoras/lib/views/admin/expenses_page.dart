import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/batches_controller.dart';
import '../../controllers/expenses_controller.dart';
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
import '../../models/expense.dart';
import '../../models/flock_batch.dart';

class ExpensesPage extends StatefulWidget {
  const ExpensesPage({super.key});

  @override
  State<ExpensesPage> createState() => _ExpensesPageState();
}

class _ExpensesPageState extends State<ExpensesPage> {
  static const Map<String, String> _expenseTypeLabels = {
    'FEEDING': 'Alimentación',
    'CHEMICALS': 'Químicos',
    'FUEL': 'Combustible',
    'TRANSPORT': 'Transporte',
    'WATER': 'Agua',
    'ELECTRICITY': 'Electricidad',
    'LABOR': 'Mano de obra',
    'REPAIRS': 'Reparaciones',
    'OTHER': 'Otro',
  };

  static const Map<String, String> _stageLabels = {
    'DEVELOPMENT': 'Desarrollo',
    'PRODUCTION': 'Producción',
    'GENERAL': 'General',
  };

  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _searchController = TextEditingController();
  final _monthController = TextEditingController();
  final _yearController = TextEditingController();

  Expense? _editingExpense;
  DateTime? _selectedDate;
  int? _selectedBatchId;
  String _selectedExpenseType = 'OTHER';
  String _selectedStage = 'GENERAL';

  String _expenseTypeFilterValue = 'ALL';
  String _stageFilterValue = 'ALL';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ExpensesController>().loadExpenses();
      context.read<BatchesController>().loadBatches();
    });
  }

  @override
  void dispose() {
    _amountController.dispose();
    _descriptionController.dispose();
    _searchController.dispose();
    _monthController.dispose();
    _yearController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      rol: AppConstants.roleAdmin,
      selectedPath: '/admin/expenses',
      title: 'Egresos',
      child: Consumer2<ExpensesController, BatchesController>(
        builder: (context, expensesController, batchesController, _) {
          final batches = batchesController.batches;
          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionTitle(
                  title: 'Gestión de egresos',
                  subtitle:
                      'Control de egresos por tipo, etapa y lote de producción.',
                ),
                if (expensesController.errorMessage != null) ...[
                  const SizedBox(height: 16),
                  _ErrorBanner(
                    message: expensesController.errorMessage!,
                    onRetry: expensesController.refresh,
                    onClose: expensesController.clearError,
                  ),
                ],
                const SizedBox(height: 24),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final isDesktop = constraints.maxWidth >= 1120;

                    if (isDesktop) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 440,
                            child: _ExpenseForm(
                              formKey: _formKey,
                              selectedDate: _selectedDate,
                              amountController: _amountController,
                              descriptionController: _descriptionController,
                              selectedExpenseType: _selectedExpenseType,
                              selectedStage: _selectedStage,
                              selectedBatchId: _selectedBatchId,
                              batches: batches,
                              expenseTypeLabels: _expenseTypeLabels,
                              stageLabels: _stageLabels,
                              editingExpense: _editingExpense,
                              isSaving: expensesController.isSaving,
                              onDateChanged: _setSelectedDate,
                              onExpenseTypeChanged: _setExpenseType,
                              onStageChanged: _setStage,
                              onBatchChanged: _setBatchId,
                              onSubmit: () => _submit(expensesController),
                              onClear: _clearForm,
                            ),
                          ),
                          const SizedBox(width: 18),
                          Expanded(
                            child: _ExpensesPanel(
                              expenses: expensesController.expenses,
                              searchController: _searchController,
                              monthController: _monthController,
                              yearController: _yearController,
                              expenseTypeFilterValue: _expenseTypeFilterValue,
                              stageFilterValue: _stageFilterValue,
                              expenseTypeLabels: _expenseTypeLabels,
                              stageLabels: _stageLabels,
                              isLoading: expensesController.isLoading,
                              isDesktop: true,
                              onExpenseTypeFilterChanged:
                                  _setExpenseTypeFilterValue,
                              onStageFilterChanged: _setStageFilterValue,
                              onApplyFilters: () =>
                                  _applyFilters(expensesController),
                              onClearFilters: () =>
                                  _clearFilters(expensesController),
                              onRefresh: expensesController.refresh,
                              onShowDetail: _showExpenseDetail,
                              onEdit: _startEdit,
                              onDelete: (expense) =>
                                  _deleteExpense(expensesController, expense),
                            ),
                          ),
                        ],
                      );
                    }

                    return Column(
                      children: [
                        _ExpenseForm(
                          formKey: _formKey,
                          selectedDate: _selectedDate,
                          amountController: _amountController,
                          descriptionController: _descriptionController,
                          selectedExpenseType: _selectedExpenseType,
                          selectedStage: _selectedStage,
                          selectedBatchId: _selectedBatchId,
                          batches: batches,
                          expenseTypeLabels: _expenseTypeLabels,
                          stageLabels: _stageLabels,
                          editingExpense: _editingExpense,
                          isSaving: expensesController.isSaving,
                          onDateChanged: _setSelectedDate,
                          onExpenseTypeChanged: _setExpenseType,
                          onStageChanged: _setStage,
                          onBatchChanged: _setBatchId,
                          onSubmit: () => _submit(expensesController),
                          onClear: _clearForm,
                        ),
                        const SizedBox(height: 18),
                        _ExpensesPanel(
                          expenses: expensesController.expenses,
                          searchController: _searchController,
                          monthController: _monthController,
                          yearController: _yearController,
                          expenseTypeFilterValue: _expenseTypeFilterValue,
                          stageFilterValue: _stageFilterValue,
                          expenseTypeLabels: _expenseTypeLabels,
                          stageLabels: _stageLabels,
                          isLoading: expensesController.isLoading,
                          isDesktop: false,
                          onExpenseTypeFilterChanged:
                              _setExpenseTypeFilterValue,
                          onStageFilterChanged: _setStageFilterValue,
                          onApplyFilters: () =>
                              _applyFilters(expensesController),
                          onClearFilters: () =>
                              _clearFilters(expensesController),
                          onRefresh: expensesController.refresh,
                          onShowDetail: _showExpenseDetail,
                          onEdit: _startEdit,
                          onDelete: (expense) =>
                              _deleteExpense(expensesController, expense),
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

  Future<void> _submit(ExpensesController expensesController) async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedDate == null) {
      _showMessage('La fecha es obligatoria', isError: true);
      return;
    }

    final amount = double.tryParse(
      _amountController.text.trim().replaceAll(',', '.'),
    );
    if (amount == null || amount <= 0) {
      _showMessage('El monto debe ser mayor a 0', isError: true);
      return;
    }

    final editingExpense = _editingExpense;
    final success = editingExpense == null
        ? await expensesController.createExpense(
            date: _selectedDate!,
            tipoEgreso: _selectedExpenseType,
            stage: _selectedStage,
            amount: amount,
            loteId: _selectedBatchId,
            description: _descriptionController.text.trim(),
          )
        : await expensesController.updateExpense(
            editingExpense.copyWith(
              date: _selectedDate!,
              tipoEgreso: _selectedExpenseType,
              stage: _selectedStage,
              amount: amount,
              loteId: _selectedBatchId,
              description: _descriptionController.text.trim(),
            ),
          );

    if (!mounted) return;

    if (success) {
      _showMessage(
        editingExpense == null
            ? 'Egreso registrado correctamente'
            : 'Egreso actualizado correctamente',
      );
      _clearForm();
      return;
    }

    _showMessage(
      expensesController.errorMessage ?? 'No se pudo guardar el egreso',
      isError: true,
    );
  }

  Future<void> _deleteExpense(
    ExpensesController expensesController,
    Expense expense,
  ) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Eliminar egreso',
      message: '¿Deseas eliminar el egreso #${expense.id}?',
      confirmLabel: 'Eliminar',
    );
    if (!confirmed) return;

    final success = await expensesController.deleteExpense(expense.id);
    if (!mounted) return;

    if (success) {
      if (_editingExpense?.id == expense.id) _clearForm();
      _showMessage('Egreso eliminado correctamente');
      return;
    }

    _showMessage(
      expensesController.errorMessage ?? 'No se pudo eliminar el egreso',
      isError: true,
    );
  }

  void _startEdit(Expense expense) {
    setState(() {
      _editingExpense = expense;
      _selectedDate = expense.date;
      _selectedExpenseType = expense.tipoEgreso;
      _selectedStage = expense.stage;
      _selectedBatchId = expense.loteId;
      _amountController.text = expense.amount.toStringAsFixed(2);
      _descriptionController.text = expense.description;
    });
  }

  void _showExpenseDetail(Expense expense) {
    showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Detalle de egreso #${expense.id}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _DetailLine(label: 'Fecha', value: Formatters.date(expense.date)),
              _DetailLine(
                label: 'Tipo',
                value:
                    _expenseTypeLabels[expense.tipoEgreso] ??
                    expense.tipoEgreso,
              ),
              _DetailLine(
                label: 'Etapa',
                value: _stageLabels[expense.stage] ?? expense.stage,
              ),
              _DetailLine(
                label: 'Monto',
                value: Formatters.currency(expense.amount),
              ),
              _DetailLine(
                label: 'Lote',
                value: expense.loteCodigo.trim().isEmpty
                    ? (expense.loteId?.toString() ?? '-')
                    : expense.loteCodigo,
              ),
              _DetailLine(
                label: 'Descripción',
                value: expense.description.trim().isEmpty
                    ? '-'
                    : expense.description.trim(),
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

  Future<void> _applyFilters(ExpensesController expensesController) {
    final tipoEgreso = _expenseTypeFilterValue == 'ALL'
        ? ''
        : _expenseTypeFilterValue;
    final stage = _stageFilterValue == 'ALL' ? '' : _stageFilterValue;
    final mes = int.tryParse(_monthController.text.trim());
    final anio = int.tryParse(_yearController.text.trim());

    return expensesController.loadExpenses(
      search: _searchController.text.trim(),
      tipoEgreso: tipoEgreso,
      stage: stage,
      mes: mes,
      anio: anio,
    );
  }

  Future<void> _clearFilters(ExpensesController expensesController) {
    setState(() {
      _searchController.clear();
      _monthController.clear();
      _yearController.clear();
      _expenseTypeFilterValue = 'ALL';
      _stageFilterValue = 'ALL';
    });
    return expensesController.loadExpenses();
  }

  void _setSelectedDate(DateTime? date) {
    setState(() => _selectedDate = date);
  }

  void _setExpenseType(String? value) {
    if (value == null) return;
    setState(() => _selectedExpenseType = value);
  }

  void _setStage(String? value) {
    if (value == null) return;
    setState(() => _selectedStage = value);
  }

  void _setBatchId(int? value) {
    setState(() => _selectedBatchId = value);
  }

  void _setExpenseTypeFilterValue(String? value) {
    if (value == null) return;
    setState(() => _expenseTypeFilterValue = value);
  }

  void _setStageFilterValue(String? value) {
    if (value == null) return;
    setState(() => _stageFilterValue = value);
  }

  void _clearForm() {
    setState(() {
      _editingExpense = null;
      _selectedDate = null;
      _selectedBatchId = null;
      _selectedExpenseType = 'OTHER';
      _selectedStage = 'GENERAL';
      _amountController.clear();
      _descriptionController.clear();
    });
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

class _ExpenseForm extends StatelessWidget {
  const _ExpenseForm({
    required this.formKey,
    required this.selectedDate,
    required this.amountController,
    required this.descriptionController,
    required this.selectedExpenseType,
    required this.selectedStage,
    required this.selectedBatchId,
    required this.batches,
    required this.expenseTypeLabels,
    required this.stageLabels,
    required this.editingExpense,
    required this.isSaving,
    required this.onDateChanged,
    required this.onExpenseTypeChanged,
    required this.onStageChanged,
    required this.onBatchChanged,
    required this.onSubmit,
    required this.onClear,
  });

  final GlobalKey<FormState> formKey;
  final DateTime? selectedDate;
  final TextEditingController amountController;
  final TextEditingController descriptionController;
  final String selectedExpenseType;
  final String selectedStage;
  final int? selectedBatchId;
  final List<FlockBatch> batches;
  final Map<String, String> expenseTypeLabels;
  final Map<String, String> stageLabels;
  final Expense? editingExpense;
  final bool isSaving;
  final ValueChanged<DateTime?> onDateChanged;
  final ValueChanged<String?> onExpenseTypeChanged;
  final ValueChanged<String?> onStageChanged;
  final ValueChanged<int?> onBatchChanged;
  final VoidCallback onSubmit;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final isEditing = editingExpense != null;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                isEditing ? 'Editar egreso' : 'Registrar egreso',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              CustomDatePickerField(
                label: 'Fecha',
                value: selectedDate,
                onChanged: onDateChanged,
                firstDate: DateTime(2020),
                lastDate: DateTime(2100),
                required: true,
              ),
              const SizedBox(height: 14),
              CustomDropdown<String>(
                key: ValueKey(selectedExpenseType),
                label: 'Tipo de egreso',
                value: selectedExpenseType,
                items: expenseTypeLabels.entries
                    .map(
                      (entry) => DropdownMenuItem<String>(
                        value: entry.key,
                        child: Text(entry.value),
                      ),
                    )
                    .toList(),
                onChanged: onExpenseTypeChanged,
                validator: (value) =>
                    value == null ? 'Tipo de egreso obligatorio' : null,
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
                    value == null ? 'Etapa obligatoria' : null,
              ),
              const SizedBox(height: 14),
              CustomDropdown<int?>(
                key: ValueKey(selectedBatchId ?? -1),
                label: 'Lote (opcional)',
                value: selectedBatchId,
                items: [
                  const DropdownMenuItem<int?>(
                    value: null,
                    child: Text('Sin lote'),
                  ),
                  ...batches.map(
                    (loteId) => DropdownMenuItem<int?>(
                      value: loteId.id,
                      child: Text(loteId.codigo),
                    ),
                  ),
                ],
                onChanged: onBatchChanged,
              ),
              const SizedBox(height: 14),
              CustomTextField(
                label: 'Monto (Bs)',
                controller: amountController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                prefixIcon: Icons.payments_rounded,
                validator: _amountValidator,
              ),
              const SizedBox(height: 14),
              CustomTextField(
                label: 'Descripción',
                controller: descriptionController,
                maxLines: 3,
                prefixIcon: Icons.notes_rounded,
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

  String? _amountValidator(String? value) {
    final requiredError = Validators.required(value, fieldName: 'Monto');
    if (requiredError != null) return requiredError;

    final amount = double.tryParse(value!.trim().replaceAll(',', '.'));
    if (amount == null || amount <= 0) {
      return 'Monto inválido';
    }
    return null;
  }
}

class _ExpensesPanel extends StatelessWidget {
  const _ExpensesPanel({
    required this.expenses,
    required this.searchController,
    required this.monthController,
    required this.yearController,
    required this.expenseTypeFilterValue,
    required this.stageFilterValue,
    required this.expenseTypeLabels,
    required this.stageLabels,
    required this.isLoading,
    required this.isDesktop,
    required this.onExpenseTypeFilterChanged,
    required this.onStageFilterChanged,
    required this.onApplyFilters,
    required this.onClearFilters,
    required this.onRefresh,
    required this.onShowDetail,
    required this.onEdit,
    required this.onDelete,
  });

  final List<Expense> expenses;
  final TextEditingController searchController;
  final TextEditingController monthController;
  final TextEditingController yearController;
  final String expenseTypeFilterValue;
  final String stageFilterValue;
  final Map<String, String> expenseTypeLabels;
  final Map<String, String> stageLabels;
  final bool isLoading;
  final bool isDesktop;
  final ValueChanged<String?> onExpenseTypeFilterChanged;
  final ValueChanged<String?> onStageFilterChanged;
  final VoidCallback onApplyFilters;
  final VoidCallback onClearFilters;
  final VoidCallback onRefresh;
  final ValueChanged<Expense> onShowDetail;
  final ValueChanged<Expense> onEdit;
  final ValueChanged<Expense> onDelete;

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
                    'Egresos registrados',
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
              label: 'Buscar por descripción o lote',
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
                    key: ValueKey(expenseTypeFilterValue),
                    label: 'Tipo de egreso',
                    value: expenseTypeFilterValue,
                    items: [
                      const DropdownMenuItem(
                        value: 'ALL',
                        child: Text('Todos'),
                      ),
                      ...expenseTypeLabels.entries.map(
                        (entry) => DropdownMenuItem<String>(
                          value: entry.key,
                          child: Text(entry.value),
                        ),
                      ),
                    ],
                    onChanged: onExpenseTypeFilterChanged,
                  ),
                ),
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
                        (entry) => DropdownMenuItem<String>(
                          value: entry.key,
                          child: Text(entry.value),
                        ),
                      ),
                    ],
                    onChanged: onStageFilterChanged,
                  ),
                ),
                SizedBox(
                  width: 130,
                  child: CustomTextField(
                    label: 'Mes',
                    controller: monthController,
                    keyboardType: TextInputType.number,
                    prefixIcon: Icons.calendar_month_rounded,
                  ),
                ),
                SizedBox(
                  width: 130,
                  child: CustomTextField(
                    label: 'Año',
                    controller: yearController,
                    keyboardType: TextInputType.number,
                    prefixIcon: Icons.event_rounded,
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
            if (isLoading && expenses.isEmpty)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (expenses.isEmpty)
              const EmptyState(
                title: 'No hay egresos para mostrar',
                message: 'Registra un egreso o ajusta los filtros.',
                icon: Icons.payments_outlined,
              )
            else if (isDesktop)
              _ExpensesTable(
                expenses: expenses,
                expenseTypeLabels: expenseTypeLabels,
                stageLabels: stageLabels,
                onShowDetail: onShowDetail,
                onEdit: onEdit,
                onDelete: onDelete,
              )
            else
              _ExpensesCards(
                expenses: expenses,
                expenseTypeLabels: expenseTypeLabels,
                stageLabels: stageLabels,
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

class _ExpensesTable extends StatelessWidget {
  const _ExpensesTable({
    required this.expenses,
    required this.expenseTypeLabels,
    required this.stageLabels,
    required this.onShowDetail,
    required this.onEdit,
    required this.onDelete,
  });

  final List<Expense> expenses;
  final Map<String, String> expenseTypeLabels;
  final Map<String, String> stageLabels;
  final ValueChanged<Expense> onShowDetail;
  final ValueChanged<Expense> onEdit;
  final ValueChanged<Expense> onDelete;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columns: const [
          DataColumn(label: Text('Fecha')),
          DataColumn(label: Text('Tipo')),
          DataColumn(label: Text('Etapa')),
          DataColumn(label: Text('Monto')),
          DataColumn(label: Text('Lote')),
          DataColumn(label: Text('Descripción')),
          DataColumn(label: Text('Acciones')),
        ],
        rows: expenses.map((expense) {
          return DataRow(
            cells: [
              DataCell(Text(Formatters.date(expense.date))),
              DataCell(
                Text(
                  expenseTypeLabels[expense.tipoEgreso] ?? expense.tipoEgreso,
                ),
              ),
              DataCell(Text(stageLabels[expense.stage] ?? expense.stage)),
              DataCell(Text(Formatters.currency(expense.amount))),
              DataCell(
                Text(
                  expense.loteCodigo.trim().isEmpty
                      ? (expense.loteId?.toString() ?? '-')
                      : expense.loteCodigo,
                ),
              ),
              DataCell(
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 220),
                  child: Text(
                    expense.description.trim().isEmpty
                        ? '-'
                        : expense.description.trim(),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                ),
              ),
              DataCell(
                Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: [
                    IconButton(
                      tooltip: 'Ver detalle',
                      visualDensity: VisualDensity.compact,
                      onPressed: () => onShowDetail(expense),
                      icon: const Icon(Icons.visibility_outlined, size: 20),
                    ),
                    IconButton(
                      tooltip: 'Editar',
                      visualDensity: VisualDensity.compact,
                      onPressed: () => onEdit(expense),
                      icon: const Icon(Icons.edit_rounded, size: 20),
                    ),
                    IconButton(
                      tooltip: 'Eliminar',
                      visualDensity: VisualDensity.compact,
                      onPressed: () => onDelete(expense),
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

class _ExpensesCards extends StatelessWidget {
  const _ExpensesCards({
    required this.expenses,
    required this.expenseTypeLabels,
    required this.stageLabels,
    required this.onShowDetail,
    required this.onEdit,
    required this.onDelete,
  });

  final List<Expense> expenses;
  final Map<String, String> expenseTypeLabels;
  final Map<String, String> stageLabels;
  final ValueChanged<Expense> onShowDetail;
  final ValueChanged<Expense> onEdit;
  final ValueChanged<Expense> onDelete;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: expenses.map((expense) {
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
                '${expenseTypeLabels[expense.tipoEgreso] ?? expense.tipoEgreso} - ${Formatters.currency(expense.amount)}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text('Fecha: ${Formatters.date(expense.date)}'),
              Text('Etapa: ${stageLabels[expense.stage] ?? expense.stage}'),
              Text(
                'Lote: ${expense.loteCodigo.trim().isEmpty ? (expense.loteId?.toString() ?? '-') : expense.loteCodigo}',
              ),
              Text(
                'Descripción: ${expense.description.trim().isEmpty ? '-' : expense.description.trim()}',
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
                    onPressed: () => onShowDetail(expense),
                  ),
                  CustomButton(
                    label: 'Editar',
                    icon: Icons.edit_rounded,
                    variant: CustomButtonVariant.secondary,
                    onPressed: () => onEdit(expense),
                  ),
                  CustomButton(
                    label: 'Eliminar',
                    icon: Icons.delete_outline_rounded,
                    variant: CustomButtonVariant.danger,
                    onPressed: () => onDelete(expense),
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

