import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../controllers/cart_controller.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/egg_category_images.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_shell.dart';
import '../../models/egg_inventory.dart';
import '../../services/api/inventory_api_service.dart';
import 'widgets/client_premium_styles.dart';
import 'widgets/client_visuals.dart';

class ClientCatalogPage extends StatefulWidget {
  const ClientCatalogPage({super.key});

  @override
  State<ClientCatalogPage> createState() => _ClientCatalogPageState();
}

class _ClientCatalogPageState extends State<ClientCatalogPage> {
  late final Future<List<EggInventory>> _catalogFuture;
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
    return AppShell(
      rol: AppConstants.roleClient,
      selectedPath: '/client/catalog',
      title: 'Catalogo',
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: ClientPremiumStyles.backgroundGradient,
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Header(
                onCart: () => context.go('/client/cart'),
                onCheckout: () => context.go('/client/checkout'),
              ),
              const SizedBox(height: 14),
              _FilterPanel(
                selectedCategory: _selectedCategory,
                onChanged: (value) => setState(() => _selectedCategory = value),
              ),
              const SizedBox(height: 14),
              FutureBuilder<List<EggInventory>>(
                future: _catalogFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 48),
                        child: CircularProgressIndicator(
                          color: ClientPremiumStyles.eggYellow,
                        ),
                      ),
                    );
                  }

                  if (snapshot.hasError) {
                    return const _MessageCard(
                      icon: Icons.wifi_off_rounded,
                      title: 'No se pudo cargar el catalogo',
                      subtitle: 'Verifica la conexion con la API.',
                    );
                  }

                  final allProducts = snapshot.data ?? const <EggInventory>[];
                  final products = _selectedCategory == 'ALL'
                      ? allProducts
                      : allProducts
                            .where(
                              (item) => item.categoria == _selectedCategory,
                            )
                            .toList();

                  if (products.isEmpty) {
                    return const _MessageCard(
                      icon: Icons.egg_outlined,
                      title: 'No hay categorias disponibles',
                      subtitle: 'Prueba otra categoria.',
                    );
                  }

                  return LayoutBuilder(
                    builder: (context, constraints) {
                      final columns = constraints.maxWidth >= 1400
                          ? 4
                          : constraints.maxWidth >= 1000
                          ? 3
                          : constraints.maxWidth >= 660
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
                          childAspectRatio: columns == 1 ? 0.92 : 0.72,
                        ),
                        itemBuilder: (context, index) {
                          final product = products[index];
                          return _ProductCard(
                            product: product,
                            selectedUnit: _unitFor(product),
                            quantity: _quantityFor(product),
                            onUnitChanged: (next) => _changeUnit(product, next),
                            onQuantityChanged: (next) =>
                                _changeQuantity(product, next),
                            onAdd: () => _addToCart(product),
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _unitFor(EggInventory product) {
    final category = product.categoria.trim().toUpperCase();
    return _selectedUnits[category] ?? 'MAPLE';
  }

  int _quantityFor(EggInventory product) {
    final category = product.categoria.trim().toUpperCase();
    final unit = _unitFor(product);
    final key = '$category|$unit';
    final max = _maxFor(product, unit);
    final current = _selectedQuantities[key] ?? 1;
    return current.clamp(1, max > 0 ? max : 1);
  }

  int _maxFor(EggInventory product, String unit) {
    return switch (unit) {
      'PACKAGE' => product.maxPackagesAllowed,
      _ => product.maxMaplesAllowed,
    };
  }

  void _changeUnit(EggInventory product, String unit) {
    final normalizedUnit = unit.trim().toUpperCase();
    final category = product.categoria.trim().toUpperCase();
    final max = _maxFor(product, normalizedUnit);
    final key = '$category|$normalizedUnit';

    setState(() {
      _selectedUnits[category] = normalizedUnit;
      final current = _selectedQuantities[key] ?? 1;
      _selectedQuantities[key] = current.clamp(1, max > 0 ? max : 1);
    });
  }

  void _changeQuantity(EggInventory product, int nextQuantity) {
    final category = product.categoria.trim().toUpperCase();
    final unit = _unitFor(product);
    final max = _maxFor(product, unit);
    final key = '$category|$unit';
    setState(() {
      _selectedQuantities[key] = nextQuantity.clamp(1, max > 0 ? max : 1);
    });
  }

  Future<void> _addToCart(EggInventory product) async {
    final unit = _unitFor(product);
    final max = _maxFor(product, unit);
    final quantity = _quantityFor(product);

    if (!product.disponible || max <= 0) {
      _showMessage(
        product.estadoLabel.isEmpty
            ? 'Producto no disponible.'
            : product.estadoLabel,
        isError: true,
      );
      return;
    }
    if (quantity > max) {
      _showMessage('La cantidad supera el stock permitido.', isError: true);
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

class _Header extends StatelessWidget {
  const _Header({required this.onCart, required this.onCheckout});

  final VoidCallback onCart;
  final VoidCallback onCheckout;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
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
                  'Catalogo premium',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: ClientPremiumStyles.textMain,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Explora categorias de huevos y agrega al carrito en segundos.',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: ClientPremiumStyles.textMuted,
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
                onPressed: onCart,
                icon: const Icon(Icons.shopping_cart_rounded),
                label: const Text('Carrito'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: ClientPremiumStyles.textMain,
                  side: const BorderSide(color: Color(0x66FFF8ED)),
                ),
              ),
              FilledButton.icon(
                onPressed: onCheckout,
                icon: const Icon(Icons.payment_rounded),
                label: const Text('Checkout'),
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
  const _FilterPanel({required this.selectedCategory, required this.onChanged});

  final String selectedCategory;
  final ValueChanged<String> onChanged;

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
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: ClientPremiumStyles.panelDecoration(
        color: ClientPremiumStyles.panelDark.withValues(alpha: 0.9),
        radius: BorderRadius.circular(20),
      ),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          _FilterChip(
            label: 'Todas',
            selected: selectedCategory == 'ALL',
            onTap: () => onChanged('ALL'),
          ),
          for (final category in _categories)
            _FilterChip(
              label: ClientVisuals.eggCategoryLabel(category),
              selected: selectedCategory == category,
              onTap: () => onChanged(category),
            ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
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
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 170),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          gradient: selected ? ClientPremiumStyles.accentGradient : null,
          color: selected ? null : const Color(0x33291D1D),
          border: Border.all(
            color: selected
                ? const Color(0x99F6C343)
                : ClientPremiumStyles.border.withValues(alpha: 0.7),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected
                ? const Color(0xFF3E1D0D)
                : ClientPremiumStyles.textMuted,
            fontWeight: FontWeight.w800,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({
    required this.product,
    required this.selectedUnit,
    required this.quantity,
    required this.onUnitChanged,
    required this.onQuantityChanged,
    required this.onAdd,
  });

  final EggInventory product;
  final String selectedUnit;
  final int quantity;
  final ValueChanged<String> onUnitChanged;
  final ValueChanged<int> onQuantityChanged;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final stockColor = ClientPremiumStyles.stockColor(
      stockActual: product.stockActual,
      stockMinimo: product.stockMinimo,
    );
    final stockLabel = product.estadoLabel.trim().isEmpty
        ? ClientPremiumStyles.stockLabel(
            stockActual: product.stockActual,
            stockMinimo: product.stockMinimo,
          )
        : product.estadoLabel;

    final imagePath = eggCategoryImage(product.categoriaHuevoLabel);
    final unitPrice = _unitPrice(product, selectedUnit);

    return Container(
      decoration: BoxDecoration(
        gradient: ClientPremiumStyles.cardGradient,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: ClientPremiumStyles.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x44000000),
            blurRadius: 18,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(22),
                ),
                child: Image.asset(
                  imagePath,
                  width: double.infinity,
                  height: 140,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      height: 140,
                      color: const Color(0xFF2B1B1B),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.egg_alt_rounded,
                        color: ClientPremiumStyles.eggYellow,
                        size: 46,
                      ),
                    );
                  },
                ),
              ),
              Positioned(
                top: 10,
                right: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: stockColor.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: stockColor.withValues(alpha: 0.6),
                    ),
                  ),
                  child: Text(
                    stockLabel,
                    style: TextStyle(
                      color: stockColor,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ],
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ClientVisuals.eggCategoryLabel(product.categoria),
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: ClientPremiumStyles.textMain,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    product.description.trim().isEmpty
                        ? 'Categoria lista para venta directa.'
                        : product.description.trim(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: ClientPremiumStyles.textMuted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _Line(
                    label: 'stock_actual',
                    value: '${product.stockActual} huevos',
                  ),
                  _Line(
                    label: 'precio_publico',
                    value: Formatters.currency(product.precioPublico),
                  ),
                  _Line(
                    label: 'precio_por_maple',
                    value: Formatters.currency(product.precioPorMaple),
                  ),
                  _Line(
                    label: 'precio_por_paquete',
                    value: Formatters.currency(product.precioPorPaquete),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: selectedUnit,
                          dropdownColor: const Color(0xFF261818),
                          style: const TextStyle(
                            color: ClientPremiumStyles.textMain,
                          ),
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
                      _Qty(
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
                      color: ClientPremiumStyles.eggYellow,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Spacer(),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: onAdd,
                      icon: const Icon(
                        Icons.add_shopping_cart_rounded,
                        size: 18,
                      ),
                      label: const Text('Agregar al carrito'),
                      style: FilledButton.styleFrom(
                        backgroundColor: ClientPremiumStyles.premiumRed,
                        foregroundColor: Colors.white,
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

  double _unitPrice(EggInventory product, String unit) {
    return switch (unit) {
      'PACKAGE' => product.precioPorPaquete,
      _ => product.precioPorMaple,
    };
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
}

class _Line extends StatelessWidget {
  const _Line({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text(
        '$label: $value',
        style: Theme.of(
          context,
        ).textTheme.bodySmall?.copyWith(color: ClientPremiumStyles.textMuted),
      ),
    );
  }
}

class _Qty extends StatelessWidget {
  const _Qty({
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
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0x55FFF8ED)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            onPressed: onMinus,
            icon: const Icon(Icons.remove_circle_outline_rounded),
            color: ClientPremiumStyles.textMuted,
            visualDensity: VisualDensity.compact,
          ),
          Text(
            '$quantity',
            style: const TextStyle(
              color: ClientPremiumStyles.textMain,
              fontWeight: FontWeight.w800,
            ),
          ),
          IconButton(
            onPressed: onPlus,
            icon: const Icon(Icons.add_circle_outline_rounded),
            color: ClientPremiumStyles.eggYellow,
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}

class _MessageCard extends StatelessWidget {
  const _MessageCard({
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
      padding: const EdgeInsets.all(24),
      decoration: ClientPremiumStyles.panelDecoration(
        color: ClientPremiumStyles.panelDark.withValues(alpha: 0.92),
        radius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Icon(icon, size: 40, color: ClientPremiumStyles.eggYellow),
          const SizedBox(height: 8),
          Text(
            title,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: ClientPremiumStyles.textMain,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: ClientPremiumStyles.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
