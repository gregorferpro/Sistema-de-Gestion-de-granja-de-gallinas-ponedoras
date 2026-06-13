import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/clients_controller.dart';
import '../../controllers/sales_controller.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/custom_button.dart';
import '../../core/widgets/custom_dropdown.dart';
import '../../core/widgets/custom_text_field.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/section_title.dart';
import '../../models/client.dart';
import '../../models/sale.dart';
import '../../models/sale_detail.dart';

String _eggCategoryLabel(String value) {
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

class SalesPage extends StatefulWidget {
  const SalesPage({super.key});

  @override
  State<SalesPage> createState() => _SalesPageState();
}

class _SalesPageState extends State<SalesPage> {
  final _formKey = GlobalKey<FormState>();
  final _dateController = TextEditingController();
  final _quantityController = TextEditingController();
  final _unitPriceController = TextEditingController();
  final _searchController = TextEditingController();

  int? _selectedClientId;
  String _selectedCategory = AppConstants.eggCategories.first;
  String _selectedPaymentMethod = AppConstants.paymentMethods.first;
  DateTime? _selectedDate;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<SalesController>().loadSales();
      context.read<ClientsController>().loadClients();
    });
  }

  @override
  void dispose() {
    _dateController.dispose();
    _quantityController.dispose();
    _unitPriceController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      rol: AppConstants.roleAdmin,
      selectedPath: '/admin/sales',
      title: 'Ventas',
      child: Consumer2<SalesController, ClientsController>(
        builder: (context, salesController, clientsController, _) {
          final sales = _filterSales(salesController.sales);
          final clients = clientsController.clients;
          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionTitle(
                  title: 'Gestión de ventas',
                  subtitle:
                      'Registro de ventas directas y consolidado de ventas convertidas desde pedidos.',
                ),
                if (salesController.errorMessage != null) ...[
                  const SizedBox(height: 16),
                  _ErrorBanner(
                    message: salesController.errorMessage!,
                    onClose: salesController.clearError,
                  ),
                ],
                const SizedBox(height: 16),
                _SalesMetrics(sales: sales),
                const SizedBox(height: 16),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final isDesktop = constraints.maxWidth >= 1120;
                    final form = _SaleForm(
                      formKey: _formKey,
                      dateController: _dateController,
                      quantityController: _quantityController,
                      unitPriceController: _unitPriceController,
                      selectedDate: _selectedDate,
                      selectedClientId: _selectedClientId,
                      selectedCategory: _selectedCategory,
                      selectedPaymentMethod: _selectedPaymentMethod,
                      clients: clients,
                      isSaving: salesController.isSaving,
                      onPickDate: _pickDate,
                      onClientChanged: (value) =>
                          setState(() => _selectedClientId = value),
                      onCategoryChanged: (value) {
                        if (value == null) return;
                        setState(() => _selectedCategory = value);
                      },
                      onPaymentChanged: (value) {
                        if (value == null) return;
                        setState(() => _selectedPaymentMethod = value);
                      },
                      onSubmit: () => _submit(salesController),
                      onClear: _clearForm,
                    );

                    final panel = _SalesPanel(
                      sales: sales,
                      searchController: _searchController,
                      isLoading: salesController.isLoading,
                      isSaving: salesController.isSaving,
                      onApplyFilter: _applyFilter,
                      onClearFilter: _clearFilter,
                      onRefresh: salesController.refresh,
                      onShowDetail: _showDetail,
                    );

                    if (isDesktop) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(width: 420, child: form),
                          const SizedBox(width: 18),
                          Expanded(child: panel),
                        ],
                      );
                    }

                    return Column(
                      children: [form, const SizedBox(height: 16), panel],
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

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 1),
      locale: const Locale('es', 'BO'),
    );
    if (picked == null) return;

    setState(() {
      _selectedDate = picked;
      _dateController.text = Formatters.date(picked);
    });
  }

  Future<void> _submit(SalesController controller) async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedClientId == null) {
      _showMessage('Selecciona un cliente', isError: true);
      return;
    }
    if (_selectedDate == null) {
      _showMessage('La fecha es obligatoria', isError: true);
      return;
    }

    final quantity = int.tryParse(_quantityController.text.trim());
    final precioUnitario = double.tryParse(
      _unitPriceController.text.trim().replaceAll(',', '.'),
    );
    if (quantity == null || quantity <= 0) {
      _showMessage('Cantidad inválida', isError: true);
      return;
    }
    if (precioUnitario == null || precioUnitario <= 0) {
      _showMessage('Precio unitario inválido', isError: true);
      return;
    }

    final success = await controller.createDirectSale(
      clienteId: _selectedClientId!,
      date: _selectedDate!,
      metodoPago: _selectedPaymentMethod,
      categoriaHuevo: _selectedCategory,
      quantity: quantity,
      precioUnitario: precioUnitario,
    );

    if (!mounted) return;

    if (success) {
      _showMessage('Venta registrada correctamente');
      _clearForm();
      return;
    }

    _showMessage(
      controller.errorMessage ?? 'No se pudo registrar la venta',
      isError: true,
    );
  }

  void _applyFilter() {
    setState(() {});
  }

  void _clearFilter() {
    _searchController.clear();
    setState(() {});
  }

  List<Sale> _filterSales(List<Sale> sales) {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) return sales;

    return sales.where((sale) {
      return '#${sale.id}'.toLowerCase().contains(query) ||
          sale.clienteNombre.toLowerCase().contains(query) ||
          sale.origin.toLowerCase().contains(query);
    }).toList();
  }

  void _clearForm() {
    setState(() {
      _selectedClientId = null;
      _selectedCategory = AppConstants.eggCategories.first;
      _selectedPaymentMethod = AppConstants.paymentMethods.first;
      _selectedDate = null;
      _dateController.clear();
      _quantityController.clear();
      _unitPriceController.clear();
    });
  }

  void _showDetail(Sale sale) {
    showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Venta #${sale.id}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _DetailLine(label: 'Cliente', value: sale.clienteNombre),
                _DetailLine(label: 'Fecha', value: Formatters.date(sale.date)),
                _DetailLine(
                  label: 'Pago',
                  value: sale.metodoPago == 'CASH' ? 'Efectivo' : 'QR',
                ),
                _DetailLine(
                  label: 'Origen',
                  value: sale.origin == 'ORDER' ? 'Pedido' : 'Directa',
                ),
                _DetailLine(
                  label: 'Total',
                  value: Formatters.currency(sale.total),
                ),
                const SizedBox(height: 10),
                Text('Detalle', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 6),
                if (sale.detalles.isEmpty)
                  const Text('-')
                else
                  ...sale.detalles.map(_detailItem),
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

  Widget _detailItem(SaleDetail detail) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text(
        '${_eggCategoryLabel(detail.categoriaHuevo)}: ${detail.quantity} x ${Formatters.currency(detail.precioUnitario)} = ${Formatters.currency(detail.subtotal)}',
      ),
    );
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppTheme.danger : AppTheme.primaryGreen,
      ),
    );
  }
}

class _SaleForm extends StatelessWidget {
  const _SaleForm({
    required this.formKey,
    required this.dateController,
    required this.quantityController,
    required this.unitPriceController,
    required this.selectedDate,
    required this.selectedClientId,
    required this.selectedCategory,
    required this.selectedPaymentMethod,
    required this.clients,
    required this.isSaving,
    required this.onPickDate,
    required this.onClientChanged,
    required this.onCategoryChanged,
    required this.onPaymentChanged,
    required this.onSubmit,
    required this.onClear,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController dateController;
  final TextEditingController quantityController;
  final TextEditingController unitPriceController;
  final DateTime? selectedDate;
  final int? selectedClientId;
  final String selectedCategory;
  final String selectedPaymentMethod;
  final List<Client> clients;
  final bool isSaving;
  final VoidCallback onPickDate;
  final ValueChanged<int?> onClientChanged;
  final ValueChanged<String?> onCategoryChanged;
  final ValueChanged<String?> onPaymentChanged;
  final VoidCallback onSubmit;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Registrar venta directa',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 14),
              CustomDropdown<int>(
                key: ValueKey(selectedClientId),
                label: 'Cliente',
                value: selectedClientId,
                items: clients
                    .map(
                      (client) => DropdownMenuItem<int>(
                        value: client.id,
                        child: Text(client.nombre),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (isSaving) return;
                  onClientChanged(value);
                },
              ),
              const SizedBox(height: 12),
              CustomTextField(
                label: 'Fecha',
                controller: dateController,
                prefixIcon: Icons.event_rounded,
                readOnly: true,
                onTap: isSaving ? null : onPickDate,
                validator: (value) =>
                    Validators.required(value, fieldName: 'Fecha'),
              ),
              const SizedBox(height: 12),
              CustomDropdown<String>(
                key: ValueKey(selectedCategory),
                label: 'Categoría',
                value: selectedCategory,
                items: AppConstants.eggCategories
                    .map(
                      (categoria) => DropdownMenuItem<String>(
                        value: categoria,
                        child: Text(_eggCategoryLabel(categoria)),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (isSaving) return;
                  onCategoryChanged(value);
                },
              ),
              const SizedBox(height: 12),
              CustomTextField(
                label: 'Cantidad',
                controller: quantityController,
                keyboardType: TextInputType.number,
                prefixIcon: Icons.pin_outlined,
                validator: (value) =>
                    Validators.positiveNumber(value, fieldName: 'Cantidad'),
              ),
              const SizedBox(height: 12),
              CustomTextField(
                label: 'Precio unitario',
                controller: unitPriceController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                prefixIcon: Icons.sell_rounded,
                validator: (value) =>
                    Validators.positiveNumber(value, fieldName: 'Precio'),
              ),
              const SizedBox(height: 12),
              CustomDropdown<String>(
                key: ValueKey(selectedPaymentMethod),
                label: 'Método de pago',
                value: selectedPaymentMethod,
                items: AppConstants.paymentMethods
                    .map(
                      (method) => DropdownMenuItem<String>(
                        value: method,
                        child: Text(method == 'CASH' ? 'Efectivo' : 'QR'),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (isSaving) return;
                  onPaymentChanged(value);
                },
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  CustomButton(
                    label: 'Guardar',
                    icon: Icons.save_rounded,
                    onPressed: isSaving ? null : onSubmit,
                  ),
                  CustomButton(
                    label: 'Limpiar',
                    icon: Icons.cleaning_services_rounded,
                    variant: CustomButtonVariant.secondary,
                    onPressed: isSaving ? null : onClear,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SalesPanel extends StatelessWidget {
  const _SalesPanel({
    required this.sales,
    required this.searchController,
    required this.isLoading,
    required this.isSaving,
    required this.onApplyFilter,
    required this.onClearFilter,
    required this.onRefresh,
    required this.onShowDetail,
  });

  final List<Sale> sales;
  final TextEditingController searchController;
  final bool isLoading;
  final bool isSaving;
  final VoidCallback onApplyFilter;
  final VoidCallback onClearFilter;
  final VoidCallback onRefresh;
  final ValueChanged<Sale> onShowDetail;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.end,
              children: [
                SizedBox(
                  width: 300,
                  child: CustomTextField(
                    label: 'Buscar por #venta, cliente u origen',
                    controller: searchController,
                    prefixIcon: Icons.search_rounded,
                  ),
                ),
                CustomButton(
                  label: 'Filtrar',
                  icon: Icons.filter_alt_rounded,
                  variant: CustomButtonVariant.secondary,
                  onPressed: onApplyFilter,
                ),
                CustomButton(
                  label: 'Limpiar',
                  icon: Icons.clear_all_rounded,
                  variant: CustomButtonVariant.secondary,
                  onPressed: onClearFilter,
                ),
                IconButton(
                  onPressed: isLoading ? null : onRefresh,
                  tooltip: 'Recargar',
                  icon: const Icon(Icons.refresh_rounded),
                ),
                if (isLoading || isSaving)
                  const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            if (isLoading && sales.isEmpty)
              const Padding(
                padding: EdgeInsets.all(28),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (sales.isEmpty)
              const EmptyState(
                title: 'No hay ventas registradas',
                message: 'Registra una venta o convierte un pedido en venta.',
                icon: Icons.point_of_sale_outlined,
              )
            else
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columns: const [
                    DataColumn(label: Text('Venta')),
                    DataColumn(label: Text('Fecha')),
                    DataColumn(label: Text('Cliente')),
                    DataColumn(label: Text('Origen')),
                    DataColumn(label: Text('Pago')),
                    DataColumn(label: Text('Total')),
                    DataColumn(label: Text('Acciones')),
                  ],
                  rows: sales.map((sale) {
                    return DataRow(
                      cells: [
                        DataCell(Text('#${sale.id}')),
                        DataCell(Text(Formatters.date(sale.date))),
                        DataCell(Text(sale.clienteNombre)),
                        DataCell(
                          Text(sale.origin == 'ORDER' ? 'Pedido' : 'Directa'),
                        ),
                        DataCell(
                          Text(
                            sale.metodoPago == 'CASH' ? 'Efectivo' : 'QR',
                          ),
                        ),
                        DataCell(Text(Formatters.currency(sale.total))),
                        DataCell(
                          IconButton(
                            tooltip: 'Detalle',
                            icon: const Icon(Icons.visibility_outlined),
                            onPressed: () => onShowDetail(sale),
                          ),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SalesMetrics extends StatelessWidget {
  const _SalesMetrics({required this.sales});

  final List<Sale> sales;

  @override
  Widget build(BuildContext context) {
    final totalAmount = sales.fold<double>(0, (sum, sale) => sum + sale.total);
    final direct = sales.where((item) => item.origin == 'DIRECT').length;
    final fromOrders = sales.where((item) => item.origin == 'ORDER').length;

    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        _MetricCard(
          label: 'Ventas registradas',
          value: sales.length.toString(),
          icon: Icons.point_of_sale_rounded,
        ),
        _MetricCard(
          label: 'Monto acumulado',
          value: Formatters.currency(totalAmount),
          icon: Icons.account_balance_wallet_rounded,
        ),
        _MetricCard(
          label: 'Directas',
          value: direct.toString(),
          icon: Icons.storefront_rounded,
        ),
        _MetricCard(
          label: 'Desde pedidos',
          value: fromOrders.toString(),
          icon: Icons.assignment_turned_in_rounded,
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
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
      width: 220,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        border: Border.all(color: AppTheme.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppTheme.primaryGreen),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppTheme.textMuted,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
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
      padding: const EdgeInsets.only(bottom: 4),
      child: Text('$label: $value'),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message, required this.onClose});

  final String message;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppTheme.danger.withValues(alpha: 0.14),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            const Icon(Icons.error_outline_rounded, color: AppTheme.danger),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            IconButton(
              onPressed: onClose,
              icon: const Icon(Icons.close_rounded),
              tooltip: 'Cerrar',
            ),
          ],
        ),
      ),
    );
  }
}



