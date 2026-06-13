import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../controllers/cart_controller.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/egg_category_images.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_shell.dart';
import '../../models/cart_item.dart';
import 'widgets/client_premium_styles.dart';

class ClientCartPage extends StatelessWidget {
  const ClientCartPage({super.key});

  @override
  Widget build(BuildContext context) {
    return AppShell(
      rol: AppConstants.roleClient,
      selectedPath: '/client/cart',
      title: 'Carrito',
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: ClientPremiumStyles.backgroundGradient,
        ),
        child: Consumer<CartController>(
          builder: (context, cartController, _) {
            if (cartController.isEmpty) {
              return _EmptyCart(
                onGoCatalog: () => context.go('/client/catalog'),
              );
            }

            return SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Header(
                    totalItems: cartController.totalItems,
                    onGoCatalog: () => context.go('/client/catalog'),
                    onGoCheckout: () => context.go('/client/checkout'),
                  ),
                  const SizedBox(height: 14),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final desktop = constraints.maxWidth >= 1050;
                      final list = Column(
                        children: [
                          for (final item in cartController.items)
                            _CartItemCard(
                              item: item,
                              onMinus: () => cartController.changeQuantity(
                                item.categoria,
                                item.quantity - 1,
                                tipoUnidad: item.tipoUnidad,
                              ),
                              onPlus: () => cartController.changeQuantity(
                                item.categoria,
                                item.quantity + 1,
                                tipoUnidad: item.tipoUnidad,
                              ),
                              onRemove: () => cartController.removeItem(
                                item.categoria,
                                tipoUnidad: item.tipoUnidad,
                              ),
                              onChangeUnit: (next) =>
                                  cartController.changeUnitType(
                                    item.categoria,
                                    fromUnit: item.tipoUnidad,
                                    toUnit: next,
                                  ),
                            ),
                        ],
                      );

                      final summary = _SummaryPanel(
                        totalItems: cartController.totalItems,
                        totalEggs: cartController.totalEggs,
                        total: cartController.totalAmount,
                        onClear: cartController.clearCart,
                        onCheckout: () => context.go('/client/checkout'),
                      );

                      if (desktop) {
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 7, child: list),
                            const SizedBox(width: 14),
                            Expanded(flex: 3, child: summary),
                          ],
                        );
                      }

                      return Column(
                        children: [list, const SizedBox(height: 12), summary],
                      );
                    },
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

class _Header extends StatelessWidget {
  const _Header({
    required this.totalItems,
    required this.onGoCatalog,
    required this.onGoCheckout,
  });

  final int totalItems;
  final VoidCallback onGoCatalog;
  final VoidCallback onGoCheckout;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: ClientPremiumStyles.panelDecoration(
        color: ClientPremiumStyles.panelSoft.withValues(alpha: 0.92),
        radius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Panel de carrito',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              color: ClientPremiumStyles.textMain,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '$totalItems productos agregados para este pedido.',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: ClientPremiumStyles.textMuted,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: onGoCatalog,
                icon: const Icon(Icons.storefront_rounded),
                label: const Text('Seguir comprando'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: ClientPremiumStyles.textMain,
                  side: const BorderSide(color: Color(0x66FFF8ED)),
                ),
              ),
              FilledButton.icon(
                onPressed: onGoCheckout,
                icon: const Icon(Icons.payment_rounded),
                label: const Text('Confirmar pedido'),
                style: FilledButton.styleFrom(
                  backgroundColor: ClientPremiumStyles.eggYellow,
                  foregroundColor: const Color(0xFF3E1D0D),
                  textStyle: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CartItemCard extends StatelessWidget {
  const _CartItemCard({
    required this.item,
    required this.onMinus,
    required this.onPlus,
    required this.onRemove,
    required this.onChangeUnit,
  });

  final CartItem item;
  final VoidCallback onMinus;
  final VoidCallback onPlus;
  final VoidCallback onRemove;
  final ValueChanged<String> onChangeUnit;

  @override
  Widget build(BuildContext context) {
    final imagePath = eggCategoryImage(item.categoriaHuevoLabel);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: ClientPremiumStyles.panelDecoration(
        color: ClientPremiumStyles.panelDark.withValues(alpha: 0.9),
        radius: BorderRadius.circular(20),
      ),
      padding: const EdgeInsets.all(14),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 780;
          final details = Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.categoriaHuevoLabel.isEmpty
                      ? item.categoria
                      : item.categoriaHuevoLabel,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: ClientPremiumStyles.textMain,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'tipo_unidad: ${_unitLabel(item.tipoUnidad)}',
                  style: const TextStyle(color: ClientPremiumStyles.textMuted),
                ),
                Text(
                  'cantidad: ${item.quantity}',
                  style: const TextStyle(color: ClientPremiumStyles.textMuted),
                ),
                Text(
                  'subtotal: ${Formatters.currency(item.subtotal)}',
                  style: const TextStyle(
                    color: ClientPremiumStyles.eggYellow,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  'precio_unitario: ${Formatters.currency(item.precioUnitario)}',
                  style: const TextStyle(color: ClientPremiumStyles.textMuted),
                ),
              ],
            ),
          );

          final controls = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: compact ? double.infinity : 170,
                child: DropdownButtonFormField<String>(
                  initialValue: item.tipoUnidad == 'PACKAGE'
                      ? 'PACKAGE'
                      : 'MAPLE',
                  dropdownColor: const Color(0xFF261818),
                  style: const TextStyle(color: ClientPremiumStyles.textMain),
                  decoration: _fieldDecoration('tipo_unidad'),
                  items: const [
                    DropdownMenuItem(value: 'MAPLE', child: Text('maple')),
                    DropdownMenuItem(value: 'PACKAGE', child: Text('paquete')),
                  ],
                  onChanged: (value) {
                    if (value == null) return;
                    onChangeUnit(value);
                  },
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    onPressed: onMinus,
                    icon: const Icon(Icons.remove_circle_outline_rounded),
                    color: ClientPremiumStyles.textMuted,
                  ),
                  Text(
                    '${item.quantity}',
                    style: const TextStyle(
                      color: ClientPremiumStyles.textMain,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  IconButton(
                    onPressed: onPlus,
                    icon: const Icon(Icons.add_circle_outline_rounded),
                    color: ClientPremiumStyles.eggYellow,
                  ),
                  IconButton(
                    onPressed: onRemove,
                    icon: const Icon(Icons.delete_outline_rounded),
                    color: ClientPremiumStyles.danger,
                  ),
                ],
              ),
            ],
          );

          final image = ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.asset(
              imagePath,
              width: compact ? double.infinity : 140,
              height: compact ? 160 : 108,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  width: compact ? double.infinity : 140,
                  height: compact ? 160 : 108,
                  color: const Color(0xFF2B1B1B),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.egg_alt_rounded,
                    color: ClientPremiumStyles.eggYellow,
                    size: 40,
                  ),
                );
              },
            ),
          );

          if (compact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                image,
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [details, const SizedBox(width: 10), controls],
                ),
              ],
            );
          }

          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              image,
              const SizedBox(width: 12),
              details,
              const SizedBox(width: 10),
              controls,
            ],
          );
        },
      ),
    );
  }

  InputDecoration _fieldDecoration(String label) {
    return InputDecoration(
      labelText: label,
      isDense: true,
      labelStyle: const TextStyle(color: ClientPremiumStyles.textMuted),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0x55FFF8ED)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: ClientPremiumStyles.eggYellow),
      ),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    );
  }

  String _unitLabel(String unit) {
    return switch (unit) {
      'PACKAGE' => 'paquete',
      _ => 'maple',
    };
  }
}

class _SummaryPanel extends StatelessWidget {
  const _SummaryPanel({
    required this.totalItems,
    required this.totalEggs,
    required this.total,
    required this.onClear,
    required this.onCheckout,
  });

  final int totalItems;
  final int totalEggs;
  final double total;
  final VoidCallback onClear;
  final VoidCallback onCheckout;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: ClientPremiumStyles.panelDecoration(
        color: ClientPremiumStyles.panelSoft.withValues(alpha: 0.92),
        radius: BorderRadius.circular(20),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Resumen',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: ClientPremiumStyles.textMain,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 10),
          _SummaryLine(label: 'Items', value: '$totalItems'),
          _SummaryLine(label: 'Huevos equivalentes', value: '$totalEggs'),
          _SummaryLine(
            label: 'Total',
            value: Formatters.currency(total),
            emphasize: true,
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onCheckout,
              icon: const Icon(Icons.check_circle_rounded),
              label: const Text('Confirmar pedido'),
              style: FilledButton.styleFrom(
                backgroundColor: ClientPremiumStyles.premiumRed,
                foregroundColor: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onClear,
              icon: const Icon(Icons.clear_all_rounded),
              label: const Text('Vaciar carrito'),
              style: OutlinedButton.styleFrom(
                foregroundColor: ClientPremiumStyles.textMain,
                side: const BorderSide(color: Color(0x66FFF8ED)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryLine extends StatelessWidget {
  const _SummaryLine({
    required this.label,
    required this.value,
    this.emphasize = false,
  });

  final String label;
  final String value;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final valueStyle = emphasize
        ? const TextStyle(
            color: ClientPremiumStyles.eggYellow,
            fontWeight: FontWeight.w900,
          )
        : const TextStyle(
            color: ClientPremiumStyles.textMuted,
            fontWeight: FontWeight.w700,
          );

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: ClientPremiumStyles.textMuted),
            ),
          ),
          Text(value, style: valueStyle),
        ],
      ),
    );
  }
}

class _EmptyCart extends StatelessWidget {
  const _EmptyCart({required this.onGoCatalog});

  final VoidCallback onGoCatalog;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: ClientPremiumStyles.panelDecoration(
          color: ClientPremiumStyles.panelDark.withValues(alpha: 0.92),
          radius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.shopping_cart_outlined,
              color: ClientPremiumStyles.eggYellow,
              size: 44,
            ),
            const SizedBox(height: 8),
            Text(
              'Tu carrito esta vacio',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: ClientPremiumStyles.textMain,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Explora el catalogo para agregar productos.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: ClientPremiumStyles.textMuted,
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: onGoCatalog,
              icon: const Icon(Icons.storefront_rounded),
              label: const Text('Ir al catalogo'),
            ),
          ],
        ),
      ),
    );
  }
}
