import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/cart_controller.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/egg_category_images.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/brand_logo.dart';
import '../../models/cart_item.dart';
import '../../models/egg_inventory.dart';
import '../../services/api/inventory_api_service.dart';
import '../client/widgets/client_premium_styles.dart';

class PublicCartPage extends StatefulWidget {
  const PublicCartPage({
    this.pendingCategory,
    this.pendingUnitType,
    this.pendingQuantity,
    super.key,
  });

  final String? pendingCategory;
  final String? pendingUnitType;
  final int? pendingQuantity;

  @override
  State<PublicCartPage> createState() => _PublicCartPageState();
}

class _PublicCartPageState extends State<PublicCartPage> {
  bool _appliedPending = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _applyPendingItem();
    });
  }

  Future<void> _applyPendingItem() async {
    if (_appliedPending) return;
    _appliedPending = true;

    final category = widget.pendingCategory?.trim().toUpperCase();
    if (category == null || category.isEmpty) return;
    final authController = context.read<AuthController>();
    if (!authController.isAuthenticated) return;

    final requestedUnit = _normalizeUnit(widget.pendingUnitType);
    final requestedQuantity = (widget.pendingQuantity ?? 1).clamp(1, 999);

    final catalog = await context
        .read<InventoryApiService>()
        .getPublicCatalog();
    EggInventory? product;
    for (final item in catalog) {
      if (item.categoria.trim().toUpperCase() == category) {
        product = item;
        break;
      }
    }
    if (product == null) return;

    final max = _maxByUnit(product, requestedUnit);
    if (max <= 0) return;
    if (!mounted) return;

    await context.read<CartController>().addProduct(
      product,
      quantity: requestedQuantity.clamp(1, max),
      tipoUnidad: requestedUnit,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Producto agregado al carrito'),
        backgroundColor: ClientPremiumStyles.green,
      ),
    );
  }

  String _normalizeUnit(String? raw) {
    final value = (raw ?? '').trim().toUpperCase();
    if (value == 'PACKAGE') return 'PACKAGE';
    return 'MAPLE';
  }

  int _maxByUnit(EggInventory product, String unit) {
    return switch (unit) {
      'PACKAGE' => product.maxPackagesAllowed,
      _ => product.maxMaplesAllowed,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ClientPremiumStyles.bgPrimary,
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: ClientPremiumStyles.backgroundGradient,
        ),
        child: SafeArea(
          child: Consumer2<CartController, AuthController>(
            builder: (context, cartController, authController, _) {
              return Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _TopBar(
                      onBackToShop: () => context.go('/'),
                      onLogin: () => _goToLogin('/public/cart'),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Carrito de compras',
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(
                            color: ClientPremiumStyles.textMain,
                            fontWeight: FontWeight.w900,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Revisa productos, cantidades y confirma tu pedido.',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: ClientPremiumStyles.textMuted,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final desktop = constraints.maxWidth >= 980;
                          final list = _CartList(
                            cartController: cartController,
                          );
                          final summary = _Summary(
                            cartController: cartController,
                            onCheckout: () => _handleCheckout(
                              authController: authController,
                              cartController: cartController,
                            ),
                          );

                          if (desktop) {
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(flex: 7, child: list),
                                const SizedBox(width: 12),
                                Expanded(flex: 3, child: summary),
                              ],
                            );
                          }

                          return ListView(
                            children: [
                              list,
                              const SizedBox(height: 12),
                              summary,
                            ],
                          );
                        },
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Future<void> _handleCheckout({
    required AuthController authController,
    required CartController cartController,
  }) async {
    if (cartController.isEmpty) {
      _showMessage('El carrito esta vacio.', isError: true);
      return;
    }

    if (!authController.isAuthenticated) {
      await _showAuthRequiredDialog(
        title: 'Inicia sesion para comprar',
        message:
            'Puedes registrarte, iniciar sesion o continuar con Google para continuar.',
        nextPath: '/public/cart',
      );
      return;
    }

    final role = (authController.currentUser?.rol ?? authController.userRole)
        ?.toUpperCase();
    if (role != AppConstants.roleClient) {
      _showMessage(
        'Solo perfiles cliente pueden confirmar pedidos.',
        isError: true,
      );
      return;
    }

    context.go('/client/checkout');
  }

  Future<void> _showAuthRequiredDialog({
    required String title,
    required String message,
    required String nextPath,
  }) async {
    await showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFFF8EFE5),
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancelar'),
            ),
            OutlinedButton(
              onPressed: () {
                Navigator.of(context).pop();
                _goToRegister(nextPath);
              },
              child: const Text('Registrarme'),
            ),
            OutlinedButton(
              onPressed: () {
                Navigator.of(context).pop();
                _goToLogin(nextPath);
              },
              child: const Text('Iniciar sesion'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.of(context).pop();
                _goToGoogle(nextPath);
              },
              child: const Text('Continuar con Google'),
            ),
          ],
        );
      },
    );
  }

  void _goToLogin(String nextPath) {
    final uri = Uri(path: '/login', queryParameters: {'next': nextPath});
    context.go(uri.toString());
  }

  void _goToGoogle(String nextPath) {
    final uri = Uri(
      path: '/login',
      queryParameters: {'next': nextPath, 'provider': 'google'},
    );
    context.go(uri.toString());
  }

  void _goToRegister(String nextPath) {
    final uri = Uri(path: '/register', queryParameters: {'next': nextPath});
    context.go(uri.toString());
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError
            ? ClientPremiumStyles.danger
            : ClientPremiumStyles.green,
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.onBackToShop, required this.onLogin});

  final VoidCallback onBackToShop;
  final VoidCallback onLogin;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: ClientPremiumStyles.panelDecoration(
        color: ClientPremiumStyles.panelSoft.withValues(alpha: 0.95),
        radius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          const SizedBox(
            width: 170,
            height: 40,
            child: BrandLogo.full(fit: BoxFit.contain),
          ),
          const Spacer(),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: onBackToShop,
                icon: const Icon(Icons.storefront_rounded),
                label: const Text('Seguir comprando'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: ClientPremiumStyles.textMain,
                  side: const BorderSide(color: Color(0x66FFF8ED)),
                ),
              ),
              FilledButton.icon(
                onPressed: onLogin,
                icon: const Icon(Icons.login_rounded),
                label: const Text('Iniciar sesion'),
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

class _CartList extends StatelessWidget {
  const _CartList({required this.cartController});

  final CartController cartController;

  @override
  Widget build(BuildContext context) {
    if (cartController.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(22),
        decoration: ClientPremiumStyles.panelDecoration(
          color: ClientPremiumStyles.panelDark.withValues(alpha: 0.92),
          radius: BorderRadius.circular(20),
        ),
        child: Column(
          children: [
            const Icon(
              Icons.shopping_cart_outlined,
              size: 42,
              color: ClientPremiumStyles.eggYellow,
            ),
            const SizedBox(height: 8),
            Text(
              'Tu carrito esta vacio',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: ClientPremiumStyles.textMain,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        for (final item in cartController.items)
          _ItemCard(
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
          ),
      ],
    );
  }
}

class _ItemCard extends StatelessWidget {
  const _ItemCard({
    required this.item,
    required this.onMinus,
    required this.onPlus,
    required this.onRemove,
  });

  final CartItem item;
  final VoidCallback onMinus;
  final VoidCallback onPlus;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final imagePath = eggCategoryImage(item.categoriaHuevoLabel);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: ClientPremiumStyles.panelDecoration(
        color: ClientPremiumStyles.panelDark.withValues(alpha: 0.9),
        radius: BorderRadius.circular(20),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 700;
          final image = ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.asset(
              imagePath,
              width: compact ? double.infinity : 130,
              height: compact ? 150 : 100,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  width: compact ? double.infinity : 130,
                  height: compact ? 150 : 100,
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

          final info = Expanded(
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
                const SizedBox(height: 6),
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
              ],
            ),
          );

          final controls = Row(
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
          );

          if (compact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                image,
                const SizedBox(height: 10),
                Row(children: [info, controls]),
              ],
            );
          }

          return Row(
            children: [image, const SizedBox(width: 10), info, controls],
          );
        },
      ),
    );
  }

  String _unitLabel(String unit) {
    return switch (unit) {
      'PACKAGE' => 'paquete',
      _ => 'maple',
    };
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.cartController, required this.onCheckout});

  final CartController cartController;
  final VoidCallback onCheckout;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: ClientPremiumStyles.panelDecoration(
        color: ClientPremiumStyles.panelSoft.withValues(alpha: 0.92),
        radius: BorderRadius.circular(20),
      ),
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
          _Line(label: 'Items', value: '${cartController.totalItems}'),
          _Line(
            label: 'Huevos equivalentes',
            value: '${cartController.totalEggs}',
          ),
          _Line(
            label: 'Total',
            value: Formatters.currency(cartController.totalAmount),
            emphasize: true,
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onCheckout,
              icon: const Icon(Icons.shopping_bag_rounded),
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
              onPressed: cartController.isEmpty
                  ? null
                  : cartController.clearCart,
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

class _Line extends StatelessWidget {
  const _Line({
    required this.label,
    required this.value,
    this.emphasize = false,
  });

  final String label;
  final String value;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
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
          Text(
            value,
            style: TextStyle(
              color: emphasize
                  ? ClientPremiumStyles.eggYellow
                  : ClientPremiumStyles.textMuted,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
