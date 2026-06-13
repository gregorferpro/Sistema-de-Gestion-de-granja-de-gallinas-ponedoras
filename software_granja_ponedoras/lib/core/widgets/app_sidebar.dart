import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../controllers/auth_controller.dart';
import '../constants/app_constants.dart';
import '../theme/app_theme.dart';
import 'brand_logo.dart';

class AppSidebar extends StatefulWidget {
  const AppSidebar({
    required this.rol,
    required this.selectedPath,
    this.compact = false,
    super.key,
  });

  final String rol;
  final String selectedPath;
  final bool compact;

  @override
  State<AppSidebar> createState() => _AppSidebarState();
}

class _AppSidebarState extends State<AppSidebar> {
  String? _hoveredPath;

  @override
  Widget build(BuildContext context) {
    final items = _itemsForRole(widget.rol);

    return Container(
      width: widget.compact ? 260 : 286,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppTheme.sidebarTop,
            AppTheme.deepGreen,
            AppTheme.sidebarBottom,
          ],
        ),
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: _SidebarBrandHeader(compact: widget.compact),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final item = items[index];
                  final selected = _isSelected(item.path);
                  final hovered = _hoveredPath == item.path;
                  return _SidebarNavTile(
                    item: item,
                    selected: selected,
                    hovered: hovered,
                    onHoverChanged: (value) {
                      setState(() => _hoveredPath = value ? item.path : null);
                    },
                    onTap: () {
                      if (Scaffold.maybeOf(context)?.isDrawerOpen ?? false) {
                        Navigator.of(context).pop();
                      }
                      context.go(item.path);
                    },
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 2, 14, 10),
              child: _RoleCard(rol: widget.rol),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: OutlinedButton.icon(
                style: ButtonStyle(
                  minimumSize: const WidgetStatePropertyAll(
                    Size.fromHeight(48),
                  ),
                  side: WidgetStateProperty.resolveWith((states) {
                    final hovered = states.contains(WidgetState.hovered);
                    return BorderSide(
                      color: hovered
                          ? Colors.white.withValues(alpha: 0.88)
                          : Colors.white.withValues(alpha: 0.55),
                    );
                  }),
                  backgroundColor: WidgetStateProperty.resolveWith((states) {
                    final pressed = states.contains(WidgetState.pressed);
                    final hovered = states.contains(WidgetState.hovered);
                    if (pressed) return Colors.white.withValues(alpha: 0.2);
                    if (hovered) return Colors.white.withValues(alpha: 0.14);
                    return Colors.white.withValues(alpha: 0.08);
                  }),
                  foregroundColor: const WidgetStatePropertyAll(Colors.white),
                  shape: WidgetStatePropertyAll(
                    RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  textStyle: const WidgetStatePropertyAll(
                    TextStyle(fontWeight: FontWeight.w700, letterSpacing: 0),
                  ),
                ),
                onPressed: () async {
                  await context.read<AuthController>().logout();
                  if (!context.mounted) return;
                  context.go('/login');
                },
                icon: const Icon(Icons.logout_rounded),
                label: const Text('Cerrar sesión'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool _isSelected(String path) {
    if (path == '/admin' || path == '/operator' || path == '/client') {
      return widget.selectedPath == path;
    }
    return widget.selectedPath.startsWith(path);
  }

  List<_SidebarItem> _itemsForRole(String rol) {
    return switch (rol) {
      AppConstants.roleAdmin => const [
        _SidebarItem('Dashboard', '/admin', Icons.dashboard_rounded),
        _SidebarItem('Usuarios', '/admin/users', Icons.group_rounded),
        _SidebarItem('Clientes', '/admin/clients', Icons.badge_rounded),
        _SidebarItem('Lotes', '/admin/batches', Icons.view_module_rounded),
        _SidebarItem(
          'Monitoreo',
          '/admin/monitoring',
          Icons.health_and_safety_rounded,
        ),
        _SidebarItem('Producción', '/admin/production', Icons.egg_rounded),
        _SidebarItem('Pedidos', '/admin/orders', Icons.assignment_rounded),
        _SidebarItem('Ventas', '/admin/sales', Icons.point_of_sale_rounded),
        _SidebarItem(
          'Inventario',
          '/admin/inventory',
          Icons.inventory_2_rounded,
        ),
        _SidebarItem('Egresos', '/admin/expenses', Icons.payments_rounded),
        _SidebarItem('Reportes', '/admin/reports', Icons.bar_chart_rounded),
      ],
      AppConstants.roleOperator => const [
        _SidebarItem('Panel operador', '/operator', Icons.speed_rounded),
        _SidebarItem(
          'Producción diaria',
          '/operator/production',
          Icons.egg_rounded,
        ),
        _SidebarItem(
          'Monitoreo avícola',
          '/operator/monitoring',
          Icons.monitor_heart_rounded,
        ),
      ],
      _ => const [
        _SidebarItem('Inicio cliente', '/client', Icons.storefront_rounded),
        _SidebarItem(
          'Catálogo',
          '/client/catalog',
          Icons.grid_view_rounded,
        ),
        _SidebarItem(
          'Carrito',
          '/client/cart',
          Icons.shopping_cart_rounded,
        ),
        _SidebarItem(
          'Checkout',
          '/client/checkout',
          Icons.payment_rounded,
        ),
        _SidebarItem(
          'Mis pedidos',
          '/client/order-estado',
          Icons.local_shipping_rounded,
        ),
        _SidebarItem('Mi perfil', '/client/profile', Icons.person_rounded),
        _SidebarItem(
          'La granja',
          '/client/info',
          Icons.eco_rounded,
        ),
      ],
    };
  }
}

class _SidebarBrandHeader extends StatelessWidget {
  const _SidebarBrandHeader({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final showText = !compact || MediaQuery.of(context).size.width >= 720;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          constraints: BoxConstraints(minHeight: compact ? 98 : 114),
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withValues(alpha: 0.11),
                Colors.white.withValues(alpha: 0.05),
              ],
            ),
            border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
          ),
          child: SizedBox(
            width: double.infinity,
            child: BrandLogo.sidebar(
              compact: compact,
              showText: showText,
              fallback: const _SidebarLogoFallback(),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Container(
          height: 1,
          width: double.infinity,
          color: Colors.white.withValues(alpha: 0.14),
        ),
      ],
    );
  }
}

class _SidebarLogoFallback extends StatelessWidget {
  const _SidebarLogoFallback();

  @override
  Widget build(BuildContext context) {
    return const Icon(Icons.egg_alt_rounded, color: Colors.white, size: 26);
  }
}

class _SidebarNavTile extends StatelessWidget {
  const _SidebarNavTile({
    required this.item,
    required this.selected,
    required this.hovered,
    required this.onHoverChanged,
    required this.onTap,
  });

  final _SidebarItem item;
  final bool selected;
  final bool hovered;
  final ValueChanged<bool> onHoverChanged;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final background = selected
        ? const Color(0xFFFFF8F1)
        : hovered
        ? Colors.white.withValues(alpha: 0.11)
        : Colors.transparent;

    final foreground = selected
        ? const Color(0xFF6F0D0D)
        : Colors.white.withValues(alpha: 0.92);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => onHoverChanged(true),
      onExit: (_) => onHoverChanged(false),
      child: AnimatedScale(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        scale: hovered && !selected ? 1.02 : 1,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected
                  ? const Color(0xFFE6D2C6)
                  : Colors.white.withValues(alpha: hovered ? 0.2 : 0.08),
            ),
            boxShadow: [
              if (selected || hovered)
                BoxShadow(
                  color: Colors.black.withValues(alpha: selected ? 0.11 : 0.06),
                  blurRadius: selected ? 12 : 8,
                  offset: const Offset(0, 4),
                ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Icon(item.icon, color: foreground, size: 21),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Text(
                        item.label,
                        style: TextStyle(
                          color: foreground,
                          fontWeight: selected
                              ? FontWeight.w800
                              : FontWeight.w600,
                          fontSize: 14,
                          letterSpacing: 0,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({required this.rol});

  final String rol;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: Colors.white.withValues(alpha: 0.1),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.person, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _roleLabel(rol),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                Text(
                  _roleSubtitle(rol),
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontWeight: FontWeight.w600,
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _roleLabel(String rol) {
    return switch (rol) {
      AppConstants.roleAdmin => 'Superusuario',
      AppConstants.roleOperator => 'Operador',
      _ => 'Cliente',
    };
  }

  String _roleSubtitle(String rol) {
    return switch (rol) {
      AppConstants.roleAdmin => 'Administrador',
      AppConstants.roleOperator => 'Registro diario',
      _ => 'Acceso cliente',
    };
  }
}

class _SidebarItem {
  const _SidebarItem(this.label, this.path, this.icon);

  final String label;
  final String path;
  final IconData icon;
}
