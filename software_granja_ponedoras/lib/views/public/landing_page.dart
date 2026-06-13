import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/cart_controller.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/egg_category_images.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/brand_logo.dart';
import '../../models/egg_inventory.dart';
import '../../services/api/inventory_api_service.dart';
import '../client/widgets/client_visuals.dart';

class LandingPage extends StatefulWidget {
  const LandingPage({super.key});

  @override
  State<LandingPage> createState() => _LandingPageState();
}

class _LandingPageState extends State<LandingPage> {
  late final Future<List<EggInventory>> _catalogFuture;
  final GlobalKey _catalogSectionKey = GlobalKey();
  final GlobalKey _footerSectionKey = GlobalKey();
  final Map<String, String> _selectedUnits = {};
  final Map<String, int> _selectedQuantities = {};
  String _selectedCategory = 'ALL';

  @override
  void initState() {
    super.initState();
    _catalogFuture = context.read<InventoryApiService>().getPublicCatalog();
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final contentPadding = width >= 1300
        ? 22.0
        : width >= 960
        ? 14.0
        : 8.0;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F8F8),
      body: SafeArea(
        child: Consumer2<AuthController, CartController>(
          builder: (context, authController, cartController, _) {
            return SingleChildScrollView(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  contentPadding,
                  contentPadding,
                  contentPadding,
                  contentPadding + 10,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _TopNavigation(
                      cartItems: cartController.totalItems,
                      onGoCatalog: _scrollToCatalog,
                      onGoCart: () => context.go('/public/cart'),
                      onGoLogin: () => _goToLogin('/public/cart'),
                      onGoOrders: () => _goToLogin('/client/order-estado'),
                      onGoAbout: _scrollToFooter,
                      onGoContact: _scrollToFooter,
                    ),
                    const SizedBox(height: 14),
                    _HeroBanner(
                      onGoCatalog: _scrollToCatalog,
                      onGoCart: () => context.go('/public/cart'),
                    ),
                    const SizedBox(height: 14),
                    const _BenefitsBand(),
                    const SizedBox(height: 24),
                    _CatalogSection(
                      sectionKey: _catalogSectionKey,
                      productsFuture: _catalogFuture,
                      selectedCategory: _selectedCategory,
                      selectedUnitFor: _selectedUnitFor,
                      quantityFor: _quantityFor,
                      onCategoryChanged: (value) {
                        setState(() => _selectedCategory = value);
                      },
                      onUnitChanged: _changeUnit,
                      onQuantityChanged: _changeQuantity,
                      onAddToCart: (product) =>
                          _handleAddToCart(product, authController),
                    ),
                    const SizedBox(height: 24),
                    _FooterBlock(sectionKey: _footerSectionKey),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _handleAddToCart(
    EggInventory product,
    AuthController authController,
  ) async {
    final unit = _selectedUnitFor(product.categoria);
    final quantity = _quantityFor(product);
    final maxAllowed = _maxFor(product, unit);

    if (!product.disponible || maxAllowed <= 0) {
      _showMessage(
        product.estadoLabel.isEmpty
            ? 'Producto no disponible'
            : product.estadoLabel,
        isError: true,
      );
      return;
    }

    if (quantity > maxAllowed) {
      _showMessage(
        'La cantidad supera el maximo permitido para esta categoria.',
        isError: true,
      );
      return;
    }

    if (!authController.isAuthenticated) {
      final nextPath = Uri(
        path: '/public/cart',
        queryParameters: {
          'add': product.categoria.trim().toUpperCase(),
          'unidad': unit,
          'qty': quantity.toString(),
        },
      ).toString();
      await _showAuthRequiredDialog(
        title: 'Inicia sesion para agregar al carrito',
        message:
            'Puedes registrarte manualmente, iniciar sesion o continuar con Google.',
        nextPath: nextPath,
      );
      return;
    }

    final role = (authController.currentUser?.rol ?? authController.userRole)
        ?.toUpperCase();
    if (role != AppConstants.roleClient) {
      _showMessage(
        'Solo perfiles cliente pueden agregar productos al carrito.',
        isError: true,
      );
      return;
    }

    await context.read<CartController>().addProduct(
      product,
      quantity: quantity,
      tipoUnidad: unit,
    );
    if (!mounted) return;
    _showMessage('Producto agregado al carrito.');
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

  void _scrollToCatalog() {
    final target = _catalogSectionKey.currentContext;
    if (target == null) return;
    Scrollable.ensureVisible(
      target,
      duration: const Duration(milliseconds: 340),
      curve: Curves.easeOut,
    );
  }

  void _scrollToFooter() {
    final target = _footerSectionKey.currentContext;
    if (target == null) return;
    Scrollable.ensureVisible(
      target,
      duration: const Duration(milliseconds: 340),
      curve: Curves.easeOut,
    );
  }

  String _selectedUnitFor(String category) {
    final normalized = category.trim().toUpperCase();
    return _selectedUnits[normalized] ?? 'MAPLE';
  }

  int _quantityFor(EggInventory product) {
    final category = product.categoria.trim().toUpperCase();
    final unit = _selectedUnitFor(category);
    final key = '$category|$unit';
    final max = _maxFor(product, unit);
    final current = _selectedQuantities[key] ?? 1;
    return current.clamp(1, max > 0 ? max : 1);
  }

  void _changeUnit(EggInventory product, String unit) {
    final category = product.categoria.trim().toUpperCase();
    final normalizedUnit = unit.trim().toUpperCase();
    setState(() {
      _selectedUnits[category] = normalizedUnit;
      final key = '$category|$normalizedUnit';
      final max = _maxFor(product, normalizedUnit);
      final current = _selectedQuantities[key] ?? 1;
      _selectedQuantities[key] = current.clamp(1, max > 0 ? max : 1);
    });
  }

  void _changeQuantity(EggInventory product, int nextQuantity) {
    final category = product.categoria.trim().toUpperCase();
    final unit = _selectedUnitFor(category);
    final key = '$category|$unit';
    final max = _maxFor(product, unit);
    setState(() {
      _selectedQuantities[key] = nextQuantity.clamp(1, max > 0 ? max : 1);
    });
  }

  int _maxFor(EggInventory product, String unit) {
    return switch (unit) {
      'PACKAGE' => product.maxPackagesAllowed,
      _ => product.maxMaplesAllowed,
    };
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
            ? const Color(0xFFC62828)
            : const Color(0xFF2E7D32),
      ),
    );
  }
}

class _TopNavigation extends StatelessWidget {
  const _TopNavigation({
    required this.cartItems,
    required this.onGoCatalog,
    required this.onGoCart,
    required this.onGoLogin,
    required this.onGoOrders,
    required this.onGoAbout,
    required this.onGoContact,
  });

  final int cartItems;
  final VoidCallback onGoCatalog;
  final VoidCallback onGoCart;
  final VoidCallback onGoLogin;
  final VoidCallback onGoOrders;
  final VoidCallback onGoAbout;
  final VoidCallback onGoContact;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final mobile = width < 980;

    final actions = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _IconCircleButton(
          icon: Icons.shopping_cart_outlined,
          badgeCount: cartItems,
          onTap: onGoCart,
        ),
        const SizedBox(width: 8),
        _IconCircleButton(icon: Icons.person_outline_rounded, onTap: onGoLogin),
      ],
    );

    if (mobile) {
      return Row(
        children: [
          const SizedBox(
            width: 160,
            height: 44,
            child: BrandLogo.full(fit: BoxFit.contain),
          ),
          const Spacer(),
          actions,
        ],
      );
    }

    return Row(
      children: [
        const SizedBox(
          width: 188,
          height: 52,
          child: BrandLogo.full(fit: BoxFit.contain),
        ),
        const Spacer(),
        Row(
          children: [
            _MenuLink(label: 'Inicio', active: true, onTap: () {}),
            _MenuLink(label: 'Catalogo', onTap: onGoCatalog),
            _MenuLink(label: 'Pedidos', onTap: onGoOrders),
            _MenuLink(label: 'Nosotros', onTap: onGoAbout),
            _MenuLink(label: 'Contacto', onTap: onGoContact),
          ],
        ),
        const Spacer(),
        actions,
      ],
    );
  }
}

class _MenuLink extends StatelessWidget {
  const _MenuLink({
    required this.label,
    required this.onTap,
    this.active = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Column(
          children: [
            Text(
              label,
              style: TextStyle(
                color: active
                    ? const Color(0xFFC1121F)
                    : const Color(0xFF2E2E2E),
                fontWeight: active ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
            const SizedBox(height: 5),
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: active ? 14 : 0,
              height: 2,
              decoration: BoxDecoration(
                color: const Color(0xFFC1121F),
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IconCircleButton extends StatelessWidget {
  const _IconCircleButton({
    required this.icon,
    required this.onTap,
    this.badgeCount = 0,
  });

  final IconData icon;
  final VoidCallback onTap;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: const Color(0xFFF7F7F7),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: const Color(0xFFE7E7E7)),
            ),
            child: Icon(icon, size: 19, color: const Color(0xFF454545)),
          ),
        ),
        if (badgeCount > 0)
          Positioned(
            right: -2,
            top: -2,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: const Color(0xFFC1121F),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                badgeCount > 99 ? '99+' : '$badgeCount',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 10,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _HeroBanner extends StatelessWidget {
  const _HeroBanner({required this.onGoCatalog, required this.onGoCart});

  final VoidCallback onGoCatalog;
  final VoidCallback onGoCart;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final mobile = width < 940;
    final heroHeight = mobile
        ? 560.0
        : width >= 1400
        ? 620.0
        : 560.0;

    return Container(
      height: heroHeight,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE8E8E8)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const DecoratedBox(
            decoration: BoxDecoration(color: Color(0xFFF7F0E7)),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: Image.asset(
              'assets/images/Banner_santiaguito.png',
              fit: BoxFit.fitHeight,
              height: heroHeight,
              filterQuality: FilterQuality.high,
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  const Color(0xF8FFFDFB),
                  const Color(0xDEFFFDFB),
                  const Color(0x85FFFDFB),
                  const Color(0x15FFFFFF),
                ],
              ),
            ),
          ),
          Positioned(
            left: mobile ? 18 : 36,
            top: mobile ? 20 : 34,
            right: mobile ? 18 : width * 0.48,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.spa_rounded,
                      size: 16,
                      color: Color(0xFF456B2B),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'CALIDAD QUE SE SIENTE',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: const Color(0xFF4C5C42),
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                RichText(
                  text: TextSpan(
                    style: Theme.of(context).textTheme.displaySmall?.copyWith(
                      color: const Color(0xFF202020),
                      fontWeight: FontWeight.w900,
                      height: 0.98,
                      fontSize: mobile ? 48 : 70,
                    ),
                    children: const [
                      TextSpan(text: 'Huevos frescos\n'),
                      TextSpan(text: 'directo de la\n'),
                      TextSpan(
                        text: 'granja',
                        style: TextStyle(color: Color(0xFFC1121F)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Compra huevos por categoria, realiza tu pedido y recibe en tu ubicacion.',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: const Color(0xFF3F3F3F),
                    fontWeight: FontWeight.w500,
                    height: 1.32,
                  ),
                ),
                const SizedBox(height: 20),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    FilledButton.icon(
                      onPressed: onGoCatalog,
                      icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                      label: const Text('Ver catalogo'),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFC1121F),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 15,
                        ),
                        textStyle: const TextStyle(fontWeight: FontWeight.w800),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: onGoCart,
                      icon: const Icon(
                        Icons.shopping_basket_outlined,
                        size: 18,
                      ),
                      label: const Text('Hacer pedido'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF2F4C2C),
                        side: const BorderSide(color: Color(0xFF94A68E)),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 15,
                        ),
                        textStyle: const TextStyle(fontWeight: FontWeight.w800),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BenefitsBand extends StatelessWidget {
  const _BenefitsBand();

  @override
  Widget build(BuildContext context) {
    final items = const [
      (
        icon: Icons.eco_rounded,
        title: 'Frescos del dia',
        subtitle: 'Recoleccion diaria',
      ),
      (
        icon: Icons.verified_user_rounded,
        title: 'Calidad garantizada',
        subtitle: 'Seleccion cuidadosa',
      ),
      (
        icon: Icons.local_shipping_rounded,
        title: 'Entrega rapida',
        subtitle: 'En tu ubicacion',
      ),
      (
        icon: Icons.groups_2_rounded,
        title: 'Venta mayor y menor',
        subtitle: 'Para todos',
      ),
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFEAEAEA)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 860) {
            return Wrap(
              spacing: 12,
              runSpacing: 10,
              children: items
                  .map(
                    (item) =>
                        SizedBox(width: 260, child: _BenefitItem(item: item)),
                  )
                  .toList(),
            );
          }

          return Row(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                Expanded(child: _BenefitItem(item: items[i])),
                if (i != items.length - 1)
                  Container(
                    width: 1,
                    height: 42,
                    color: const Color(0xFFECECEC),
                  ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _BenefitItem extends StatelessWidget {
  const _BenefitItem({required this.item});

  final ({IconData icon, String title, String subtitle}) item;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: const Color(0xFFF4F8F1),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: const Color(0xFFDCE6D8)),
            ),
            child: Icon(item.icon, size: 18, color: const Color(0xFF516E44)),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: const Color(0xFF212121),
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  item.subtitle,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: const Color(0xFF6A6A6A),
                    fontWeight: FontWeight.w500,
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

class _CatalogSection extends StatelessWidget {
  const _CatalogSection({
    required this.sectionKey,
    required this.productsFuture,
    required this.selectedCategory,
    required this.selectedUnitFor,
    required this.quantityFor,
    required this.onCategoryChanged,
    required this.onUnitChanged,
    required this.onQuantityChanged,
    required this.onAddToCart,
  });

  final GlobalKey sectionKey;
  final Future<List<EggInventory>> productsFuture;
  final String selectedCategory;
  final String Function(String category) selectedUnitFor;
  final int Function(EggInventory product) quantityFor;
  final ValueChanged<String> onCategoryChanged;
  final void Function(EggInventory product, String unit) onUnitChanged;
  final void Function(EggInventory product, int quantity) onQuantityChanged;
  final Future<void> Function(EggInventory product) onAddToCart;

  static const List<String> _categories = [
    'FIRST',
    'SECOND',
    'THIRD',
    'FOURTH',
    'FIFTH',
    'CRACKED',
    'STAINED',
    'EXTRA',
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      key: sectionKey,
      width: double.infinity,
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.spa_rounded, size: 15, color: Color(0xFF5C7B45)),
              const SizedBox(width: 6),
              Text(
                'NUESTRAS CATEGORIAS',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: const Color(0xFF5D724B),
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          RichText(
            textAlign: TextAlign.center,
            text: TextSpan(
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: const Color(0xFF212121),
                fontWeight: FontWeight.w900,
                height: 1.08,
              ),
              children: const [
                TextSpan(text: 'Encuentra el huevo ideal\n'),
                TextSpan(
                  text: 'para ti',
                  style: TextStyle(color: Color(0xFFC1121F)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              _CategoryChip(
                label: 'Todas',
                selected: selectedCategory == 'ALL',
                onTap: () => onCategoryChanged('ALL'),
              ),
              for (final category in _categories)
                _CategoryChip(
                  label: ClientVisuals.eggCategoryLabel(category),
                  selected: selectedCategory == category,
                  onTap: () => onCategoryChanged(category),
                ),
            ],
          ),
          const SizedBox(height: 16),
          FutureBuilder<List<EggInventory>>(
            future: productsFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: CircularProgressIndicator(),
                );
              }

              if (snapshot.hasError) {
                return const _CatalogMessage(
                  icon: Icons.wifi_off_rounded,
                  title: 'No se pudo cargar el catalogo',
                  subtitle: 'Verifica la conexion con la API.',
                );
              }

              final allProducts = snapshot.data ?? const <EggInventory>[];
              final products = selectedCategory == 'ALL'
                  ? allProducts
                  : allProducts
                        .where((item) => item.categoria == selectedCategory)
                        .toList();

              if (products.isEmpty) {
                return const _CatalogMessage(
                  icon: Icons.inventory_2_outlined,
                  title: 'No hay productos en esta categoria',
                  subtitle: 'Prueba otro filtro.',
                );
              }

              return LayoutBuilder(
                builder: (context, constraints) {
                  final columns = constraints.maxWidth >= 1240
                      ? 3
                      : constraints.maxWidth >= 820
                      ? 2
                      : 1;

                  return GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: products.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      mainAxisExtent: columns == 1 ? 470 : 430,
                    ),
                    itemBuilder: (context, index) {
                      final product = products[index];
                      return _EggProductCard(
                        product: product,
                        selectedUnit: selectedUnitFor(product.categoria),
                        quantity: quantityFor(product),
                        onUnitChanged: (next) => onUnitChanged(product, next),
                        onQuantityChanged: (next) =>
                            onQuantityChanged(product, next),
                        onAddToCart: () => onAddToCart(product),
                      );
                    },
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFC1121F) : Colors.white,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: selected ? const Color(0xFFC1121F) : const Color(0xFFE4E4E4),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : const Color(0xFF4C4C4C),
            fontWeight: FontWeight.w700,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}

class _EggProductCard extends StatelessWidget {
  const _EggProductCard({
    required this.product,
    required this.selectedUnit,
    required this.quantity,
    required this.onUnitChanged,
    required this.onQuantityChanged,
    required this.onAddToCart,
  });

  final EggInventory product;
  final String selectedUnit;
  final int quantity;
  final ValueChanged<String> onUnitChanged;
  final ValueChanged<int> onQuantityChanged;
  final VoidCallback onAddToCart;

  @override
  Widget build(BuildContext context) {
    final imagePath = eggCategoryImage(product.categoriaHuevoLabel);
    final stockInfo = _stockInfo(product);
    final unitPrice = _priceForUnit(product, selectedUnit);
    final canSell = stockInfo.canSell && unitPrice > 0;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE8E8E8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(14),
                ),
                child: Image.asset(
                  imagePath,
                  width: double.infinity,
                  height: 138,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      width: double.infinity,
                      height: 138,
                      color: const Color(0xFFF2F2F2),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.egg_alt_rounded,
                        color: Color(0xFFC1893C),
                        size: 42,
                      ),
                    );
                  },
                ),
              ),
              Positioned(
                right: 10,
                top: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: stockInfo.color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: stockInfo.color.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Text(
                    stockInfo.label,
                    style: TextStyle(
                      color: stockInfo.color,
                      fontWeight: FontWeight.w700,
                      fontSize: 11,
                    ),
                  ),
                ),
              ),
            ],
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ClientVisuals.eggCategoryLabel(product.categoria),
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: const Color(0xFF1E1E1E),
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    product.description.trim().isEmpty
                        ? 'Huevos seleccionados para venta diaria.'
                        : product.description.trim(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: const Color(0xFF696969),
                    ),
                  ),
                  const SizedBox(height: 8),
                  _InfoLine(
                    label: 'stock_actual',
                    value: '${product.stockActual}',
                  ),
                  _InfoLine(
                    label: 'precio_publico',
                    value: Formatters.currency(product.precioPublico),
                  ),
                  _InfoLine(
                    label: 'precio_por_maple',
                    value: Formatters.currency(product.precioPorMaple),
                  ),
                  _InfoLine(
                    label: 'precio_por_paquete',
                    value: Formatters.currency(product.precioPorPaquete),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: selectedUnit,
                          isDense: true,
                          decoration: _fieldDecoration('tipo_unidad'),
                          items: const [
                            DropdownMenuItem(
                              value: 'MAPLE',
                              child: Text('maple'),
                            ),
                            DropdownMenuItem(
                              value: 'PACKAGE',
                              child: Text('paquete'),
                            ),
                          ],
                          onChanged: (value) {
                            if (value == null) return;
                            onUnitChanged(value);
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      _QuantityBox(
                        quantity: quantity,
                        onMinus: () => onQuantityChanged(quantity - 1),
                        onPlus: () => onQuantityChanged(quantity + 1),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${Formatters.currency(unitPrice)} x $quantity = ${Formatters.currency(unitPrice * quantity)}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: const Color(0xFF545454),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: canSell ? onAddToCart : null,
                      icon: const Icon(
                        Icons.add_shopping_cart_rounded,
                        size: 18,
                      ),
                      label: Text(
                        canSell ? 'Agregar al carrito' : 'No disponible',
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFC1121F),
                        disabledBackgroundColor: const Color(0xFFE5E5E5),
                        disabledForegroundColor: const Color(0xFF8B8B8B),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(9),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  ({Color color, String label, bool canSell}) _stockInfo(EggInventory product) {
    if (!product.disponible || product.stockActual <= 0) {
      return (color: const Color(0xFFD84B45), label: 'Agotado', canSell: false);
    }
    if (product.stockActual <= product.stockMinimo ||
        product.availableMaples <= 2) {
      return (
        color: const Color(0xFFF09A2A),
        label: 'Poco stock',
        canSell: true,
      );
    }
    return (color: const Color(0xFF2E9D56), label: 'Disponible', canSell: true);
  }

  double _priceForUnit(EggInventory product, String unit) {
    return switch (unit) {
      'PACKAGE' => product.precioPorPaquete,
      _ => product.precioPorMaple,
    };
  }

  InputDecoration _fieldDecoration(String label) {
    return InputDecoration(
      labelText: label,
      isDense: true,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Color(0xFFE1E1E1)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Color(0xFFC1121F)),
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Text(
        '$label: $value',
        style: Theme.of(
          context,
        ).textTheme.bodySmall?.copyWith(color: const Color(0xFF666666)),
      ),
    );
  }
}

class _QuantityBox extends StatelessWidget {
  const _QuantityBox({
    required this.quantity,
    required this.onMinus,
    required this.onPlus,
  });

  final int quantity;
  final VoidCallback onMinus;
  final VoidCallback onPlus;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E2E2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            onPressed: onMinus,
            icon: const Icon(Icons.remove_circle_outline_rounded),
            visualDensity: VisualDensity.compact,
            color: const Color(0xFF8D8D8D),
          ),
          Text(
            '$quantity',
            style: const TextStyle(
              color: Color(0xFF333333),
              fontWeight: FontWeight.w700,
            ),
          ),
          IconButton(
            onPressed: onPlus,
            icon: const Icon(Icons.add_circle_outline_rounded),
            visualDensity: VisualDensity.compact,
            color: const Color(0xFF4F6C41),
          ),
        ],
      ),
    );
  }
}

class _CatalogMessage extends StatelessWidget {
  const _CatalogMessage({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE8E8E8)),
      ),
      child: Column(
        children: [
          Icon(icon, size: 36, color: const Color(0xFFB51622)),
          const SizedBox(height: 8),
          Text(
            title,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: const Color(0xFF252525),
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: const Color(0xFF696969)),
          ),
        ],
      ),
    );
  }
}

class _FooterBlock extends StatelessWidget {
  const _FooterBlock({required this.sectionKey});

  final GlobalKey sectionKey;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: sectionKey,
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFFBFBFB),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFEAEAEA)),
      ),
      child: Wrap(
        spacing: 16,
        runSpacing: 12,
        children: const [
          _FooterInfo(
            icon: Icons.location_on_rounded,
            title: 'Ubicacion',
            subtitle: 'Santiaguito, Cochabamba - Bolivia',
          ),
          _FooterInfo(
            icon: Icons.phone_rounded,
            title: 'Telefono',
            subtitle: '+591 78002431',
          ),
          _FooterInfo(
            icon: Icons.local_shipping_rounded,
            title: 'Entrega',
            subtitle: 'Coordinada en tu zona',
          ),
          _FooterInfo(
            icon: Icons.schedule_rounded,
            title: 'Horario',
            subtitle: 'Lun a Sab 08:00 - 18:00',
          ),
        ],
      ),
    );
  }
}

class _FooterInfo extends StatelessWidget {
  const _FooterInfo({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: const Color(0xFFF2F6EE),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Icon(icon, size: 18, color: const Color(0xFF557247)),
        ),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: Color(0xFF2A2A2A),
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              subtitle,
              style: const TextStyle(
                color: Color(0xFF666666),
                fontWeight: FontWeight.w500,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
