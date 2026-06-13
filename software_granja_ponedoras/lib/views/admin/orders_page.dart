import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/orders_controller.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/custom_button.dart';
import '../../core/widgets/custom_dropdown.dart';
import '../../core/widgets/custom_text_field.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/section_title.dart';
import '../../core/widgets/status_chip.dart';
import '../../models/order.dart';
import '../../models/order_detail.dart';

class OrdersPage extends StatefulWidget {
  const OrdersPage({super.key});

  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage> {
  static const Map<String, String> _statusLabels = {
    'PENDING': 'Pendiente',
    'CONFIRMED': 'Confirmado',
    'IN_PREPARATION': 'En preparación',
    'DELIVERED': 'Entregado',
    'CANCELLED': 'Cancelado',
    'REJECTED': 'Rechazado',
  };

  final _searchController = TextEditingController();
  String _statusFilter = 'ALL';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<OrdersController>().loadOrders();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authController = context.watch<AuthController>();
    final currentRole = (authController.currentUser?.rol ??
            authController.userRole ??
            '')
        .toUpperCase();

    return AppShell(
      rol: AppConstants.roleAdmin,
      selectedPath: '/admin/orders',
      title: 'Gestión de pedidos',
      child: Consumer<OrdersController>(
        builder: (context, ordersController, _) {
          final filteredOrders = _filterOrders(ordersController.orders);
          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionTitle(
                  title: 'Gestión de pedidos',
                  subtitle:
                      'Flujo operativo: pendiente, confirmar, preparar, entregar, rechazar y cancelar.',
                ),
                if (ordersController.errorMessage != null) ...[
                  const SizedBox(height: 16),
                  _ErrorBanner(
                    message: ordersController.errorMessage!,
                    onClose: ordersController.clearError,
                  ),
                ],
                const SizedBox(height: 16),
                _MetricsRow(orders: filteredOrders),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      crossAxisAlignment: WrapCrossAlignment.end,
                      children: [
                        SizedBox(
                          width: 320,
                          child: CustomTextField(
                            label: 'Buscar por cliente, observación o #pedido',
                            controller: _searchController,
                            prefixIcon: Icons.search_rounded,
                          ),
                        ),
                        SizedBox(
                          width: 220,
                          child: CustomDropdown<String>(
                            key: ValueKey(_statusFilter),
                            label: 'Estado',
                            value: _statusFilter,
                            items: [
                              const DropdownMenuItem(
                                value: 'ALL',
                                child: Text('Todos'),
                              ),
                              ..._statusLabels.entries.map(
                                (entry) => DropdownMenuItem<String>(
                                  value: entry.key,
                                  child: Text(entry.value),
                                ),
                              ),
                            ],
                            onChanged: (value) {
                              if (value == null) return;
                              setState(() => _statusFilter = value);
                            },
                          ),
                        ),
                        CustomButton(
                          label: 'Filtrar',
                          icon: Icons.filter_alt_rounded,
                          variant: CustomButtonVariant.secondary,
                          onPressed: () => _applyFilters(ordersController),
                        ),
                        CustomButton(
                          label: 'Limpiar',
                          icon: Icons.clear_all_rounded,
                          variant: CustomButtonVariant.secondary,
                          onPressed: () => _clearFilters(ordersController),
                        ),
                        IconButton(
                          onPressed: ordersController.isLoading
                              ? null
                              : ordersController.refresh,
                          tooltip: 'Recargar',
                          icon: const Icon(Icons.refresh_rounded),
                        ),
                        if (ordersController.isLoading ||
                            ordersController.isSavingAction)
                          const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: _buildOrdersContent(
                      ordersController,
                      filteredOrders,
                      currentRole: currentRole,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildOrdersContent(
    OrdersController controller,
    List<Order> filteredOrders,
    {required String currentRole}
  ) {
    if (controller.isLoading && filteredOrders.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (filteredOrders.isEmpty) {
      return const EmptyState(
        title: 'No hay pedidos para mostrar',
        message: 'Prueba ajustando filtros o recarga la lista.',
        icon: Icons.assignment_outlined,
      );
    }

    final isDesktop = MediaQuery.sizeOf(context).width >= 1100;
    if (isDesktop) {
      return _OrdersTable(
        orders: filteredOrders,
        currentRole: currentRole,
        isBusy: controller.isSavingAction,
        onShowDetail: _showOrderDetail,
        onActionSelected: (order, action) =>
            _executeAction(controller, order, action),
      );
    }

    return _OrdersCards(
      orders: filteredOrders,
      currentRole: currentRole,
      isBusy: controller.isSavingAction,
      onShowDetail: _showOrderDetail,
      onActionSelected: (order, action) =>
          _executeAction(controller, order, action),
    );
  }

  Future<void> _applyFilters(OrdersController controller) {
    final estado = _statusFilter == 'ALL' ? '' : _statusFilter;
    return controller.loadOrders(
      estado: estado,
      search: _searchController.text.trim(),
    );
  }

  Future<void> _clearFilters(OrdersController controller) async {
    setState(() {
      _searchController.clear();
      _statusFilter = 'ALL';
    });
    await controller.loadOrders();
  }

  List<Order> _filterOrders(List<Order> orders) {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) return orders;

    return orders.where((order) {
      final estadoLabel = _statusLabel(order.estado).toLowerCase();
      return '#${order.id}'.toLowerCase().contains(query) ||
          order.clienteNombre.toLowerCase().contains(query) ||
          order.estado.toLowerCase().contains(query) ||
          estadoLabel.contains(query) ||
          order.observation.toLowerCase().contains(query);
    }).toList();
  }

  Future<void> _executeAction(
    OrdersController controller,
    Order order,
    _OrderAction action,
  ) async {
    if (controller.isSavingAction) return;

    bool success = false;
    switch (action) {
      case _OrderAction.deliver:
        final confirmed = await _confirmStatusChange(
          title: 'Confirmar entrega',
          content: '¿Confirmas que el pedido #${order.id} fue entregado?',
          confirmLabel: 'Sí, entregar',
        );
        if (!confirmed || !mounted) return;
        success = await controller.deliverOrder(order.id);
        break;
      case _OrderAction.confirm:
        final confirmed = await _confirmStatusChange(
          title: 'Confirmar pedido',
          content: '¿Confirmas el pedido #${order.id}?',
          confirmLabel: 'Sí, confirmar',
        );
        if (!confirmed || !mounted) return;
        success = await controller.confirmOrder(order.id);
        break;
      case _OrderAction.prepare:
        final confirmed = await _confirmStatusChange(
          title: 'Enviar a preparación',
          content: '¿Mover pedido #${order.id} a preparación?',
          confirmLabel: 'Sí, preparar',
        );
        if (!confirmed || !mounted) return;
        success = await controller.prepareOrder(order.id);
        break;
      case _OrderAction.reject:
        final comentario = await _promptStatusComment(
          order: order,
          title: 'Rechazar pedido',
          submitLabel: 'Rechazar pedido',
          reasonLabel: 'Motivo de rechazo',
        );
        if (comentario == null || !mounted) return;
        success = await controller.rejectOrder(order.id, comentario: comentario);
        break;
      case _OrderAction.cancel:
        final comentario = await _promptStatusComment(
          order: order,
          title: 'Cancelar pedido',
          submitLabel: 'Cancelar pedido',
          reasonLabel: 'Motivo de cancelación',
        );
        if (comentario == null || !mounted) return;
        success = await controller.cancelOrder(order.id, comentario: comentario);
        break;
    }

    if (!mounted) return;

    final message = success
        ? _successMessage(action)
        : (controller.errorMessage ?? 'No se pudo completar la operación');
    _showMessage(message, isError: !success);
  }

  Future<bool> _confirmStatusChange({
    required String title,
    required String content,
    required String confirmLabel,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(title),
          content: Text(content),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('No'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(confirmLabel),
            ),
          ],
        );
      },
    );

    return result ?? false;
  }

  Future<String?> _promptStatusComment({
    required Order order,
    required String title,
    required String submitLabel,
    required String reasonLabel,
  }) async {
    final reasonController = TextEditingController();
    String? validationError;

    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text('$title #${order.id}'),
              content: SizedBox(
                width: 420,
                child: TextField(
                  controller: reasonController,
                  autofocus: true,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: reasonLabel,
                    hintText: 'Escribe el motivo',
                    errorText: validationError,
                    border: const OutlineInputBorder(),
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Cerrar'),
                ),
                FilledButton(
                  onPressed: () {
                    final reason = reasonController.text.trim();
                    if (reason.isEmpty) {
                      setDialogState(() {
                        validationError = 'El comentario es obligatorio';
                      });
                      return;
                    }
                    Navigator.of(dialogContext).pop(reason);
                  },
                  child: Text(submitLabel),
                ),
              ],
            );
          },
        );
      },
    );

    reasonController.dispose();
    return result;
  }

  void _showOrderDetail(Order order) {
    showDialog<void>(
      context: context,
      builder: (context) {
        final fechaEntrega = order.fechaEntrega == null
            ? '-'
            : Formatters.date(order.fechaEntrega!);
        final horaEntrega = order.horaEntrega ?? '-';
        final location = order.ubicacionEntrega;

        return AlertDialog(
          title: Text('Pedido #${order.id}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _DetailLine(label: 'Cliente', value: order.clienteNombre),
                _DetailLine(label: 'Estado', value: _statusLabel(order.estado)),
                _DetailLine(
                  label: 'Fecha de pedido',
                  value: Formatters.date(order.fechaPedido),
                ),
                _DetailLine(
                  label: 'Entrega',
                  value: '$fechaEntrega - $horaEntrega',
                ),
                _DetailLine(
                  label: 'Pago',
                  value: order.metodoPago == 'CASH' ? 'Efectivo' : 'QR',
                ),
                _DetailLine(
                  label: 'Total',
                  value: Formatters.currency(order.total),
                ),
                _DetailLine(
                  label: 'Observación',
                  value: order.observation.trim().isEmpty
                      ? '-'
                      : order.observation.trim(),
                ),
                const SizedBox(height: 8),
                Text('Detalle', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 6),
                if (order.detalles.isEmpty)
                  const Text('-')
                else
                  ...order.detalles.map(_buildDetailItem),
                const SizedBox(height: 10),
                Text(
                  'Ubicación de entrega',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                if (location == null)
                  const Text('Sin ubicación registrada')
                else ...[
                  _DetailLine(label: 'Dirección', value: location.direccion),
                  _DetailLine(
                    label: 'Referencia',
                    value: location.reference.trim().isEmpty
                        ? '-'
                        : location.reference.trim(),
                  ),
                ],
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

  Widget _buildDetailItem(OrderDetail detail) {
    final unitLabel = _unitLabel(detail.tipoUnidad, detail.quantity);
    final eggsLabel = detail.cantidadHuevos > 0
        ? ' (${detail.cantidadHuevos} huevos)'
        : '';
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text(
        '${_eggCategoryLabel(detail.categoriaHuevo)}: ${detail.quantity} $unitLabel$eggsLabel x ${Formatters.currency(detail.precioUnitario)} = ${Formatters.currency(detail.subtotal)}',
      ),
    );
  }

  String _statusLabel(String estado) => _statusLabels[estado] ?? estado;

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

  String _unitLabel(String tipoUnidad, int quantity) {
    final normalized = tipoUnidad.trim().toUpperCase();
    return switch (normalized) {
      'MAPLE' => quantity == 1 ? 'maple' : 'maples',
      'PACKAGE' => quantity == 1 ? 'paquete' : 'paquetes',
      _ => quantity == 1 ? 'unidad' : 'unidades',
    };
  }

  String _successMessage(_OrderAction action) {
    return switch (action) {
      _OrderAction.confirm => 'Pedido confirmado correctamente',
      _OrderAction.prepare => 'Pedido enviado a preparación',
      _OrderAction.deliver => 'Pedido entregado correctamente',
      _OrderAction.reject => 'Pedido rechazado correctamente',
      _OrderAction.cancel => 'Pedido cancelado correctamente',
    };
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

class _MetricsRow extends StatelessWidget {
  const _MetricsRow({required this.orders});

  final List<Order> orders;

  @override
  Widget build(BuildContext context) {
    final pending = _countStatus(orders, 'PENDING');
    final confirmed = _countStatus(orders, 'CONFIRMED');
    final inPreparation = _countStatus(orders, 'IN_PREPARATION');
    final delivered = _countStatus(orders, 'DELIVERED');
    final cancelled = _countStatus(orders, 'CANCELLED');
    final totalAmount = orders.fold<double>(
      0,
      (sum, order) => sum + order.total,
    );

    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        _MetricCard(
          label: 'Total pedidos',
          value: orders.length.toString(),
          icon: Icons.receipt_long_rounded,
        ),
        _MetricCard(
          label: 'Pendientes',
          value: pending.toString(),
          icon: Icons.pending_actions_rounded,
        ),
        _MetricCard(
          label: 'Confirmados',
          value: confirmed.toString(),
          icon: Icons.verified_rounded,
        ),
        _MetricCard(
          label: 'En preparación',
          value: inPreparation.toString(),
          icon: Icons.inventory_2_rounded,
        ),
        _MetricCard(
          label: 'Cancelados',
          value: cancelled.toString(),
          icon: Icons.cancel_outlined,
        ),
        _MetricCard(
          label: 'Entregados',
          value: delivered.toString(),
          icon: Icons.local_shipping_rounded,
        ),
        _MetricCard(
          label: 'Monto total',
          value: Formatters.currency(totalAmount),
          icon: Icons.payments_rounded,
        ),
      ],
    );
  }

  int _countStatus(List<Order> orders, String estado) {
    return orders.where((item) => item.estado == estado).length;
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
      width: 210,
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

class _OrdersTable extends StatelessWidget {
  const _OrdersTable({
    required this.orders,
    required this.currentRole,
    required this.isBusy,
    required this.onShowDetail,
    required this.onActionSelected,
  });

  final List<Order> orders;
  final String currentRole;
  final bool isBusy;
  final ValueChanged<Order> onShowDetail;
  final void Function(Order order, _OrderAction action) onActionSelected;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columns: const [
          DataColumn(label: Text('Pedido')),
          DataColumn(label: Text('Cliente')),
          DataColumn(label: Text('Fecha pedido')),
          DataColumn(label: Text('Entrega')),
          DataColumn(label: Text('Pago')),
          DataColumn(label: Text('Total')),
          DataColumn(label: Text('Estado')),
          DataColumn(label: Text('Acciones')),
        ],
        rows: orders.map((order) {
          final fechaEntrega = order.fechaEntrega == null
              ? '-'
              : Formatters.date(order.fechaEntrega!);
          return DataRow(
            cells: [
              DataCell(Text('#${order.id}')),
              DataCell(Text(order.clienteNombre)),
              DataCell(Text(Formatters.date(order.fechaPedido))),
              DataCell(Text('$fechaEntrega ${order.horaEntrega ?? ''}')),
              DataCell(Text(order.metodoPago == 'CASH' ? 'Efectivo' : 'QR')),
              DataCell(Text(Formatters.currency(order.total))),
              DataCell(StatusChip(label: order.estado)),
              DataCell(
                Row(
                  children: [
                    IconButton(
                      tooltip: 'Detalle',
                      icon: const Icon(Icons.visibility_outlined),
                      onPressed: () => onShowDetail(order),
                    ),
                    PopupMenuButton<_OrderAction>(
                      enabled: !isBusy,
                      tooltip: 'Acciones',
                      icon: const Icon(Icons.more_horiz_rounded),
                      onSelected: (action) => onActionSelected(order, action),
                      itemBuilder: (context) {
                        final actions = _actionsFor(
                          estado: order.estado,
                          rol: currentRole,
                        );
                        return actions
                            .map(
                              (action) => PopupMenuItem<_OrderAction>(
                                value: action,
                                child: Text(_actionLabel(action)),
                              ),
                            )
                            .toList();
                      },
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

class _OrdersCards extends StatelessWidget {
  const _OrdersCards({
    required this.orders,
    required this.currentRole,
    required this.isBusy,
    required this.onShowDetail,
    required this.onActionSelected,
  });

  final List<Order> orders;
  final String currentRole;
  final bool isBusy;
  final ValueChanged<Order> onShowDetail;
  final void Function(Order order, _OrderAction action) onActionSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: orders.map((order) {
        final actions = _actionsFor(estado: order.estado, rol: currentRole);
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    '#${order.id}',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: 8),
                  StatusChip(label: order.estado),
                  const Spacer(),
                  IconButton(
                    onPressed: () => onShowDetail(order),
                    icon: const Icon(Icons.visibility_outlined),
                    tooltip: 'Detalle',
                  ),
                ],
              ),
              Text(
                order.clienteNombre,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                'Pedido: ${Formatters.date(order.fechaPedido)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              Text(
                'Entrega: ${order.fechaEntrega == null ? '-' : Formatters.date(order.fechaEntrega!)} ${order.horaEntrega ?? ''}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              Text(
                'Total: ${Formatters.currency(order.total)}',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: actions
                    .map(
                      (action) => OutlinedButton(
                        onPressed: isBusy
                            ? null
                            : () => onActionSelected(order, action),
                        child: Text(_actionLabel(action)),
                      ),
                    )
                    .toList(),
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

enum _OrderAction { confirm, prepare, deliver, reject, cancel }

List<_OrderAction> _actionsFor({required String estado, required String rol}) {
  final canOperate = rol == AppConstants.roleAdmin ||
      rol == AppConstants.roleOperator;
  if (!canOperate) return const [];

  final normalized = estado.toUpperCase();
  return switch (normalized) {
    'PENDING' => const [
      _OrderAction.confirm,
      _OrderAction.reject,
      _OrderAction.cancel,
    ],
    'CONFIRMED' => const [_OrderAction.prepare, _OrderAction.cancel],
    'IN_PREPARATION' => const [_OrderAction.deliver],
    _ => const [],
  };
}

String _actionLabel(_OrderAction action) {
  return switch (action) {
    _OrderAction.confirm => 'Confirmar',
    _OrderAction.prepare => 'Preparar',
    _OrderAction.deliver => 'Entregar',
    _OrderAction.reject => 'Rechazar',
    _OrderAction.cancel => 'Cancelar',
  };
}




