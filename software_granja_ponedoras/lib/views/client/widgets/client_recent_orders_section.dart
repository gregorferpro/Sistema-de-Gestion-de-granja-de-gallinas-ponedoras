import 'package:flutter/material.dart';

import '../../../core/utils/formatters.dart';
import '../../../models/order.dart';
import 'client_visuals.dart';

class ClientRecentOrdersSection extends StatelessWidget {
  const ClientRecentOrdersSection({
    required this.orders,
    required this.isLoading,
    required this.onRefresh,
    required this.onViewAll,
    required this.onViewDetail,
    super.key,
  });

  final List<Order> orders;
  final bool isLoading;
  final VoidCallback onRefresh;
  final VoidCallback onViewAll;
  final ValueChanged<Order> onViewDetail;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: ClientVisuals.bgCard,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: ClientVisuals.borderSoft),
        boxShadow: const [
          BoxShadow(
            color: Color(0x10000000),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Mis pedidos recientes',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: ClientVisuals.textDark,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0,
                  ),
                ),
              ),
              IconButton(
                onPressed: isLoading ? null : onRefresh,
                tooltip: 'Recargar',
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (isLoading && orders.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (orders.isEmpty)
            const _OrdersEmptyState()
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final recentOrders = orders.take(6).toList();
                if (constraints.maxWidth >= 960) {
                  return _OrdersTable(
                    orders: recentOrders,
                    onViewDetail: onViewDetail,
                  );
                }
                return _OrdersCards(
                  orders: recentOrders,
                  onViewDetail: onViewDetail,
                );
              },
            ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton.icon(
              onPressed: onViewAll,
              icon: const Icon(Icons.open_in_new_rounded, size: 18),
              label: const Text('Ver mis pedidos'),
              style: OutlinedButton.styleFrom(
                foregroundColor: ClientVisuals.primaryDark,
                side: const BorderSide(color: ClientVisuals.borderSoft),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                textStyle: const TextStyle(
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OrdersTable extends StatelessWidget {
  const _OrdersTable({required this.orders, required this.onViewDetail});

  final List<Order> orders;
  final ValueChanged<Order> onViewDetail;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columnSpacing: 24,
        columns: const [
          DataColumn(label: Text('Pedido')),
          DataColumn(label: Text('Fecha')),
          DataColumn(label: Text('Entrega')),
          DataColumn(label: Text('Total')),
          DataColumn(label: Text('Estado')),
          DataColumn(label: Text('Accion')),
        ],
        rows: orders.map((order) {
          final fechaEntrega = order.fechaEntrega == null
              ? '-'
              : Formatters.date(order.fechaEntrega!);
          return DataRow(
            cells: [
              DataCell(Text('#${order.id}')),
              DataCell(Text(Formatters.date(order.fechaPedido))),
              DataCell(Text('$fechaEntrega ${order.horaEntrega ?? ''}')),
              DataCell(Text(Formatters.currency(order.total))),
              DataCell(_StatusBadge(estado: order.estado)),
              DataCell(
                TextButton(
                  onPressed: () => onViewDetail(order),
                  child: const Text('Ver detalle'),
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
  const _OrdersCards({required this.orders, required this.onViewDetail});

  final List<Order> orders;
  final ValueChanged<Order> onViewDetail;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: orders.map((order) {
        final fechaEntrega = order.fechaEntrega == null
            ? '-'
            : Formatters.date(order.fechaEntrega!);
        return Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: ClientVisuals.borderSoft),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Pedido #${order.id}',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: ClientVisuals.textDark,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0,
                      ),
                    ),
                  ),
                  _StatusBadge(estado: order.estado),
                ],
              ),
              const SizedBox(height: 8),
              Text('Fecha: ${Formatters.date(order.fechaPedido)}'),
              Text('Entrega: $fechaEntrega ${order.horaEntrega ?? ''}'),
              Text('Total: ${Formatters.currency(order.total)}'),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => onViewDetail(order),
                  icon: const Icon(Icons.visibility_outlined, size: 18),
                  label: const Text('Ver detalle'),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.estado});

  final String estado;

  @override
  Widget build(BuildContext context) {
    final color = ClientVisuals.orderStatusColor(estado);
    final label = ClientVisuals.orderStatusLabel(estado);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.32)),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w800,
          letterSpacing: 0,
        ),
      ),
    );
  }
}

class _OrdersEmptyState extends StatelessWidget {
  const _OrdersEmptyState();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: ClientVisuals.borderSoft),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.receipt_long_outlined,
            size: 48,
            color: ClientVisuals.textSoft,
          ),
          const SizedBox(height: 10),
          Text(
            'Aún no tienes pedidos',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: ClientVisuals.textDark,
              fontWeight: FontWeight.w800,
              letterSpacing: 0,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Cuando registres un pedido, podrás seguir su estado desde aquí.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: ClientVisuals.textSoft,
              letterSpacing: 0,
            ),
          ),
        ],
      ),
    );
  }
}

