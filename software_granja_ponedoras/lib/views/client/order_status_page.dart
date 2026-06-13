import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../controllers/orders_controller.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_shell.dart';
import '../../models/order.dart';
import '../../models/order_detail.dart';
import 'widgets/client_premium_styles.dart';
import 'widgets/client_visuals.dart';

class OrderStatusPage extends StatefulWidget {
  const OrderStatusPage({super.key});

  @override
  State<OrderStatusPage> createState() => _OrderStatusPageState();
}

class _OrderStatusPageState extends State<OrderStatusPage> {
  final TextEditingController _searchController = TextEditingController();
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
    return AppShell(
      rol: AppConstants.roleClient,
      selectedPath: '/client/order-estado',
      title: 'Mis pedidos',
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: ClientPremiumStyles.backgroundGradient,
        ),
        child: Consumer<OrdersController>(
          builder: (context, ordersController, _) {
            final orders = _filterOrders(ordersController.orders);
            return SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Header(
                    total: orders.length,
                    onNewOrder: () => context.go('/client/catalog'),
                    onRefresh: ordersController.isLoading
                        ? null
                        : ordersController.refresh,
                  ),
                  const SizedBox(height: 12),
                  _FilterPanel(
                    searchController: _searchController,
                    statusFilter: _statusFilter,
                    onStatusChanged: (status) {
                      setState(() => _statusFilter = status);
                    },
                    onApply: () => _applyFilters(ordersController),
                    onClear: () => _clearFilters(ordersController),
                  ),
                  const SizedBox(height: 12),
                  _StatsRow(orders: orders),
                  const SizedBox(height: 12),
                  if (ordersController.isLoading && orders.isEmpty)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 40),
                        child: CircularProgressIndicator(
                          color: ClientPremiumStyles.eggYellow,
                        ),
                      ),
                    )
                  else if (orders.isEmpty)
                    const _EmptyState()
                  else
                    for (final order in orders)
                      _OrderCard(
                        order: order,
                        onOpen: () => _showOrderDetail(order),
                      ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _applyFilters(OrdersController controller) {
    final status = _statusFilter == 'ALL' ? '' : _statusFilter;
    return controller.loadOrders(estado: status);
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
      final statusLabel = ClientVisuals.orderStatusLabel(
        order.estado,
      ).toLowerCase();
      final address = order.ubicacionEntrega?.direccion.toLowerCase() ?? '';
      return '#${order.id}'.toLowerCase().contains(query) ||
          statusLabel.contains(query) ||
          order.estado.toLowerCase().contains(query) ||
          order.observation.toLowerCase().contains(query) ||
          address.contains(query);
    }).toList();
  }

  void _showOrderDetail(Order order) {
    showDialog<void>(
      context: context,
      builder: (context) {
        final entrega = order.fechaEntrega == null
            ? '-'
            : Formatters.date(order.fechaEntrega!);
        final hora = order.horaEntrega ?? '-';
        final location = order.ubicacionEntrega;

        return AlertDialog(
          backgroundColor: const Color(0xFFF8EFE5),
          title: Text('Pedido #${order.id}'),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _DetailLine(
                  label: 'estado',
                  value: ClientVisuals.orderStatusLabel(order.estado),
                ),
                _DetailLine(
                  label: 'fecha_pedido',
                  value: Formatters.date(order.fechaPedido),
                ),
                _DetailLine(label: 'fecha_entrega', value: '$entrega $hora'),
                _DetailLine(
                  label: 'metodo_pago',
                  value: order.metodoPago == 'CASH' ? 'Efectivo' : 'QR',
                ),
                _DetailLine(
                  label: 'total',
                  value: Formatters.currency(order.total),
                ),
                _DetailLine(
                  label: 'observacion',
                  value: order.observation.trim().isEmpty
                      ? '-'
                      : order.observation.trim(),
                ),
                const SizedBox(height: 8),
                Text(
                  'detalle_pedido',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                if (order.detalles.isEmpty)
                  const Text('-')
                else
                  ...order.detalles.map(_detailLine),
                const SizedBox(height: 10),
                Text(
                  'ubicacion_entrega',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                if (location == null)
                  const Text('Sin ubicacion registrada')
                else ...[
                  _DetailLine(label: 'direccion', value: location.direccion),
                  _DetailLine(
                    label: 'referencia',
                    value: location.reference.trim().isEmpty
                        ? '-'
                        : location.reference.trim(),
                  ),
                  _DetailLine(
                    label: 'latitud',
                    value: location.latitude?.toStringAsFixed(6) ?? '-',
                  ),
                  _DetailLine(
                    label: 'longitud',
                    value: location.longitude?.toStringAsFixed(6) ?? '-',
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

  Widget _detailLine(OrderDetail detail) {
    final unitLabel = _unitLabel(detail.tipoUnidad, detail.quantity);
    final eggsLabel = detail.cantidadHuevos > 0
        ? ' (${detail.cantidadHuevos} huevos)'
        : '';
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text(
        '${ClientVisuals.eggCategoryLabel(detail.categoriaHuevo)}: ${detail.quantity} $unitLabel$eggsLabel x ${Formatters.currency(detail.precioUnitario)} = ${Formatters.currency(detail.subtotal)}',
      ),
    );
  }

  String _unitLabel(String unit, int quantity) {
    return switch (unit) {
      'MAPLE' => quantity == 1 ? 'maple' : 'maples',
      'PACKAGE' => quantity == 1 ? 'paquete' : 'paquetes',
      _ => quantity == 1 ? 'unidad' : 'unidades',
    };
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.total,
    required this.onNewOrder,
    required this.onRefresh,
  });

  final int total;
  final VoidCallback onNewOrder;
  final VoidCallback? onRefresh;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: ClientPremiumStyles.panelDecoration(
        color: ClientPremiumStyles.panelSoft.withValues(alpha: 0.92),
        radius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Mis pedidos',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: ClientPremiumStyles.textMain,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Consulta estado, entrega y total de cada pedido.',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: ClientPremiumStyles.textMuted,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Pedidos visibles: $total',
                  style: const TextStyle(
                    color: ClientPremiumStyles.eggYellow,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: onRefresh,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Recargar'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: ClientPremiumStyles.textMain,
                  side: const BorderSide(color: Color(0x66FFF8ED)),
                ),
              ),
              FilledButton.icon(
                onPressed: onNewOrder,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Nuevo pedido'),
                style: FilledButton.styleFrom(
                  backgroundColor: ClientPremiumStyles.eggYellow,
                  foregroundColor: const Color(0xFF3E1D0D),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FilterPanel extends StatelessWidget {
  const _FilterPanel({
    required this.searchController,
    required this.statusFilter,
    required this.onStatusChanged,
    required this.onApply,
    required this.onClear,
  });

  final TextEditingController searchController;
  final String statusFilter;
  final ValueChanged<String> onStatusChanged;
  final VoidCallback onApply;
  final VoidCallback onClear;

  static const List<String> _statuses = [
    'ALL',
    'PENDING',
    'CONFIRMED',
    'IN_PREPARATION',
    'DELIVERED',
    'CANCELLED',
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: ClientPremiumStyles.panelDecoration(
        color: ClientPremiumStyles.panelDark.withValues(alpha: 0.9),
        radius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: searchController,
            style: const TextStyle(color: ClientPremiumStyles.textMain),
            decoration: InputDecoration(
              hintText: 'Buscar por pedido, estado o observacion',
              hintStyle: const TextStyle(color: ClientPremiumStyles.textMuted),
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: ClientPremiumStyles.textMuted,
              ),
              filled: true,
              fillColor: const Color(0x33241818),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0x55FFF8ED)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: ClientPremiumStyles.eggYellow,
                ),
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final status in _statuses)
                ChoiceChip(
                  label: Text(
                    status == 'ALL'
                        ? 'Todos'
                        : ClientVisuals.orderStatusLabel(status),
                  ),
                  selected: statusFilter == status,
                  onSelected: (_) => onStatusChanged(status),
                  selectedColor: ClientPremiumStyles.eggYellow,
                  backgroundColor: const Color(0x33291D1D),
                  labelStyle: TextStyle(
                    color: statusFilter == status
                        ? const Color(0xFF3E1D0D)
                        : ClientPremiumStyles.textMuted,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: onApply,
                icon: const Icon(Icons.filter_alt_rounded),
                label: const Text('Aplicar'),
                style: FilledButton.styleFrom(
                  backgroundColor: ClientPremiumStyles.premiumRed,
                  foregroundColor: Colors.white,
                ),
              ),
              OutlinedButton.icon(
                onPressed: onClear,
                icon: const Icon(Icons.clear_all_rounded),
                label: const Text('Limpiar'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: ClientPremiumStyles.textMain,
                  side: const BorderSide(color: Color(0x66FFF8ED)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow({required this.orders});

  final List<Order> orders;

  @override
  Widget build(BuildContext context) {
    int count(String status) =>
        orders.where((item) => item.estado == status).length;

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        _Stat(label: 'Pendientes', value: '${count('PENDING')}'),
        _Stat(label: 'Confirmados', value: '${count('CONFIRMED')}'),
        _Stat(label: 'En preparacion', value: '${count('IN_PREPARATION')}'),
        _Stat(label: 'Entregados', value: '${count('DELIVERED')}'),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 170),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: ClientPremiumStyles.panelDecoration(
        color: ClientPremiumStyles.panelDark.withValues(alpha: 0.9),
        radius: BorderRadius.circular(16),
        elevated: false,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: ClientPremiumStyles.textMuted),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              color: ClientPremiumStyles.eggYellow,
              fontWeight: FontWeight.w900,
              fontSize: 24,
            ),
          ),
        ],
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order, required this.onOpen});

  final Order order;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final entrega = order.fechaEntrega == null
        ? '-'
        : Formatters.date(order.fechaEntrega!);
    final address = order.ubicacionEntrega?.direccion.trim() ?? '';
    final statusColor = ClientPremiumStyles.statusColor(order.estado);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: ClientPremiumStyles.panelDecoration(
        color: ClientPremiumStyles.panelDark.withValues(alpha: 0.9),
        radius: BorderRadius.circular(18),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 820;
          final info = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    'Pedido #${order.id}',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: ClientPremiumStyles.textMain,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: statusColor.withValues(alpha: 0.6),
                      ),
                    ),
                    child: Text(
                      ClientVisuals.orderStatusLabel(order.estado),
                      style: TextStyle(
                        color: statusColor,
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Fecha pedido: ${Formatters.date(order.fechaPedido)}',
                style: const TextStyle(color: ClientPremiumStyles.textMuted),
              ),
              Text(
                'Fecha entrega: $entrega ${order.horaEntrega ?? ''}',
                style: const TextStyle(color: ClientPremiumStyles.textMuted),
              ),
              Text(
                'Total: ${Formatters.currency(order.total)}',
                style: const TextStyle(
                  color: ClientPremiumStyles.eggYellow,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                'Ubicacion: ${address.isEmpty ? '-' : address}',
                style: const TextStyle(color: ClientPremiumStyles.textMuted),
              ),
            ],
          );

          final action = OutlinedButton.icon(
            onPressed: onOpen,
            icon: const Icon(Icons.visibility_outlined),
            label: const Text('Ver detalle'),
            style: OutlinedButton.styleFrom(
              foregroundColor: ClientPremiumStyles.textMain,
              side: const BorderSide(color: Color(0x66FFF8ED)),
            ),
          );

          if (compact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [info, const SizedBox(height: 8), action],
            );
          }

          return Row(
            children: [
              Expanded(child: info),
              const SizedBox(width: 10),
              action,
            ],
          );
        },
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: ClientPremiumStyles.panelDecoration(
        color: ClientPremiumStyles.panelDark.withValues(alpha: 0.9),
        radius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.local_shipping_outlined,
            size: 42,
            color: ClientPremiumStyles.eggYellow,
          ),
          const SizedBox(height: 8),
          Text(
            'Aun no tienes pedidos',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: ClientPremiumStyles.textMain,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Cuando registres un pedido, podras ver su seguimiento aqui.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: ClientPremiumStyles.textMuted,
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
      padding: const EdgeInsets.only(bottom: 6),
      child: RichText(
        text: TextSpan(
          style: Theme.of(context).textTheme.bodyMedium,
          children: [
            TextSpan(
              text: '$label: ',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            TextSpan(text: value),
          ],
        ),
      ),
    );
  }
}
