import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/orders_controller.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_shell.dart';
import '../../models/order.dart';
import 'widgets/client_premium_styles.dart';
import 'widgets/client_visuals.dart';

class ClientHomePage extends StatefulWidget {
  const ClientHomePage({super.key});

  @override
  State<ClientHomePage> createState() => _ClientHomePageState();
}

class _ClientHomePageState extends State<ClientHomePage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<OrdersController>().loadOrders();
    });
  }

  @override
  Widget build(BuildContext context) {
    final userName =
        context.watch<AuthController>().currentUser?.nombre.trim() ?? '';
    final greetingName = userName.isEmpty ? 'Cliente' : userName;

    return AppShell(
      rol: AppConstants.roleClient,
      selectedPath: '/client',
      title: 'Inicio cliente',
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: ClientPremiumStyles.backgroundGradient,
        ),
        child: Consumer<OrdersController>(
          builder: (context, ordersController, _) {
            final orders = ordersController.orders;
            return SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Hero(name: greetingName),
                  const SizedBox(height: 12),
                  _ActionRow(
                    onCatalog: () => context.go('/client/catalog'),
                    onCart: () => context.go('/client/cart'),
                    onCheckout: () => context.go('/client/checkout'),
                    onOrders: () => context.go('/client/order-estado'),
                  ),
                  const SizedBox(height: 12),
                  _Metrics(orders: orders),
                  const SizedBox(height: 12),
                  _RecentOrders(
                    orders: orders,
                    isLoading: ordersController.isLoading,
                    onRefresh: ordersController.refresh,
                    onSeeAll: () => context.go('/client/order-estado'),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: ClientPremiumStyles.panelDecoration(
        color: ClientPremiumStyles.panelSoft.withValues(alpha: 0.92),
        radius: BorderRadius.circular(26),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Bienvenido, $name',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              color: ClientPremiumStyles.textMain,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Gestiona pedidos de huevos, confirma entregas y compra por categoria en un solo panel.',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: ClientPremiumStyles.textMuted,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: const [
              _Badge(text: 'Frescos del dia'),
              _Badge(text: 'Venta mayor y menor'),
              _Badge(text: 'Calidad garantizada'),
              _Badge(text: 'Entrega rapida'),
            ],
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: const Color(0x33291D1D),
        border: Border.all(color: ClientPremiumStyles.border),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: ClientPremiumStyles.textMuted,
          fontWeight: FontWeight.w800,
          fontSize: 12,
        ),
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.onCatalog,
    required this.onCart,
    required this.onCheckout,
    required this.onOrders,
  });

  final VoidCallback onCatalog;
  final VoidCallback onCart;
  final VoidCallback onCheckout;
  final VoidCallback onOrders;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        _ActionButton(
          icon: Icons.grid_view_rounded,
          label: 'Ver catalogo',
          onTap: onCatalog,
        ),
        _ActionButton(
          icon: Icons.shopping_cart_rounded,
          label: 'Abrir carrito',
          onTap: onCart,
        ),
        _ActionButton(
          icon: Icons.payment_rounded,
          label: 'Checkout',
          onTap: onCheckout,
        ),
        _ActionButton(
          icon: Icons.local_shipping_rounded,
          label: 'Mis pedidos',
          onTap: onOrders,
        ),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: onTap,
      icon: Icon(icon),
      label: Text(label),
      style: FilledButton.styleFrom(
        backgroundColor: ClientPremiumStyles.premiumRed,
        foregroundColor: Colors.white,
        textStyle: const TextStyle(fontWeight: FontWeight.w800),
      ),
    );
  }
}

class _Metrics extends StatelessWidget {
  const _Metrics({required this.orders});

  final List<Order> orders;

  @override
  Widget build(BuildContext context) {
    int count(String status) =>
        orders.where((item) => item.estado == status).length;

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        _MetricCard(label: 'Pendientes', value: '${count('PENDING')}'),
        _MetricCard(label: 'Confirmados', value: '${count('CONFIRMED')}'),
        _MetricCard(
          label: 'En preparacion',
          value: '${count('IN_PREPARATION')}',
        ),
        _MetricCard(label: 'Entregados', value: '${count('DELIVERED')}'),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 180),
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
          const SizedBox(height: 4),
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

class _RecentOrders extends StatelessWidget {
  const _RecentOrders({
    required this.orders,
    required this.isLoading,
    required this.onRefresh,
    required this.onSeeAll,
  });

  final List<Order> orders;
  final bool isLoading;
  final VoidCallback onRefresh;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    final recent = orders.take(4).toList();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: ClientPremiumStyles.panelDecoration(
        color: ClientPremiumStyles.panelDark.withValues(alpha: 0.9),
        radius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Ultimos pedidos',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: ClientPremiumStyles.textMain,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              IconButton(
                onPressed: isLoading ? null : onRefresh,
                icon: const Icon(
                  Icons.refresh_rounded,
                  color: ClientPremiumStyles.textMuted,
                ),
              ),
              OutlinedButton(
                onPressed: onSeeAll,
                style: OutlinedButton.styleFrom(
                  foregroundColor: ClientPremiumStyles.textMain,
                  side: const BorderSide(color: Color(0x66FFF8ED)),
                ),
                child: const Text('Ver todos'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (isLoading && recent.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: CircularProgressIndicator(
                  color: ClientPremiumStyles.eggYellow,
                ),
              ),
            )
          else if (recent.isEmpty)
            const Text(
              'Aun no tienes pedidos registrados.',
              style: TextStyle(color: ClientPremiumStyles.textMuted),
            )
          else
            for (final order in recent)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0x33251A1A),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: ClientPremiumStyles.border),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Pedido #${order.id}',
                            style: const TextStyle(
                              color: ClientPremiumStyles.textMain,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            'Entrega: ${order.fechaEntrega == null ? '-' : Formatters.date(order.fechaEntrega!)} ${order.horaEntrega ?? ''}',
                            style: const TextStyle(
                              color: ClientPremiumStyles.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: ClientPremiumStyles.statusColor(
                          order.estado,
                        ).withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: ClientPremiumStyles.statusColor(
                            order.estado,
                          ).withValues(alpha: 0.65),
                        ),
                      ),
                      child: Text(
                        ClientVisuals.orderStatusLabel(order.estado),
                        style: TextStyle(
                          color: ClientPremiumStyles.statusColor(order.estado),
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      Formatters.currency(order.total),
                      style: const TextStyle(
                        color: ClientPremiumStyles.eggYellow,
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
