import 'package:flutter/material.dart';

import '../../../core/widgets/brand_logo.dart';
import 'client_visuals.dart';

class ClientHeaderBanner extends StatelessWidget {
  const ClientHeaderBanner({
    required this.clienteNombre,
    required this.onCreateOrder,
    required this.onViewOrders,
    required this.onUpdateLocation,
    super.key,
  });

  final String clienteNombre;
  final VoidCallback onCreateOrder;
  final VoidCallback onViewOrders;
  final VoidCallback onUpdateLocation;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 1060;
        final isTablet = constraints.maxWidth >= 760 && !isDesktop;
        final horizontalPadding = isDesktop
            ? 30.0
            : isTablet
            ? 24.0
            : 18.0;
        final titleSize = isDesktop
            ? 44.0
            : isTablet
            ? 38.0
            : 31.0;

        final content = [
          _HeroCopy(
            clienteNombre: clienteNombre,
            titleSize: titleSize,
            onCreateOrder: onCreateOrder,
            onViewOrders: onViewOrders,
            onUpdateLocation: onUpdateLocation,
          ),
          if (isDesktop) const SizedBox(width: 24),
          _HeroBannerMedia(isDesktop: isDesktop),
        ];

        return Container(
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                ClientVisuals.primaryDark,
                ClientVisuals.primary,
                ClientVisuals.primaryStrong.withValues(alpha: 0.92),
              ],
            ),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Stack(
            children: [
              Positioned(
                top: -74,
                right: -54,
                child: _SoftCircle(
                  size: isDesktop ? 210 : 170,
                  color: Colors.white.withValues(alpha: 0.08),
                ),
              ),
              Positioned(
                left: -48,
                bottom: -82,
                child: _SoftCircle(
                  size: isDesktop ? 200 : 150,
                  color: Colors.white.withValues(alpha: 0.07),
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: horizontalPadding,
                  vertical: isDesktop ? 30 : 24,
                ),
                child: isDesktop
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 6, child: content[0]),
                          Expanded(flex: 4, child: content[2]),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          content[0],
                          const SizedBox(height: 18),
                          content[1],
                        ],
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _HeroCopy extends StatelessWidget {
  const _HeroCopy({
    required this.clienteNombre,
    required this.titleSize,
    required this.onCreateOrder,
    required this.onViewOrders,
    required this.onUpdateLocation,
  });

  final String clienteNombre;
  final double titleSize;
  final VoidCallback onCreateOrder;
  final VoidCallback onViewOrders;
  final VoidCallback onUpdateLocation;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const BrandLogo.full(width: 250, fit: BoxFit.contain),
        const SizedBox(height: 14),
        Text(
          'Avícola Santiaguito',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            letterSpacing: 0,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Huevos frescos del productor al consumidor',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            color: Colors.white,
            fontSize: titleSize,
            fontWeight: FontWeight.w800,
            height: 1.08,
            letterSpacing: 0,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Pedidos al por mayor y menor con seguimiento de estado, entrega y confirmación en linea. Hola, $clienteNombre.',
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
            color: Colors.white.withValues(alpha: 0.9),
            height: 1.45,
            fontWeight: FontWeight.w500,
            letterSpacing: 0,
          ),
        ),
        const SizedBox(height: 22),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _HeroActionButton(
              label: 'Hacer pedido',
              icon: Icons.add_shopping_cart_rounded,
              onPressed: onCreateOrder,
              variant: _HeroActionVariant.primary,
            ),
            _HeroActionButton(
              label: 'Ver mis pedidos',
              icon: Icons.receipt_long_rounded,
              onPressed: onViewOrders,
              variant: _HeroActionVariant.secondary,
            ),
            _HeroActionButton(
              label: 'Actualizar ubicación',
              icon: Icons.edit_location_alt_rounded,
              onPressed: onUpdateLocation,
              variant: _HeroActionVariant.secondary,
            ),
          ],
        ),
      ],
    );
  }
}

class _HeroBannerMedia extends StatelessWidget {
  const _HeroBannerMedia({required this.isDesktop});

  final bool isDesktop;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        minHeight: isDesktop ? 250 : 160,
        maxHeight: isDesktop ? 298 : 210,
      ),
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: const BrandLogo.banner(fit: BoxFit.contain),
        ),
      ),
    );
  }
}

enum _HeroActionVariant { primary, secondary }

class _HeroActionButton extends StatelessWidget {
  const _HeroActionButton({
    required this.label,
    required this.onPressed,
    required this.variant,
    required this.icon,
  });

  final String label;
  final VoidCallback onPressed;
  final _HeroActionVariant variant;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final style = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(Size(176, 52)),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      ),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      side: WidgetStateProperty.resolveWith((states) {
        final isFocused = states.contains(WidgetState.focused);
        if (variant == _HeroActionVariant.primary) {
          return BorderSide(
            color: const Color(0xFFFFE3D3),
            width: isFocused ? 2 : 1.2,
          );
        }
        final isPressed = states.contains(WidgetState.pressed);
        final borderColor = isPressed
            ? Colors.white
            : Colors.white.withValues(alpha: 0.88);
        return BorderSide(color: borderColor, width: isFocused ? 2 : 1.2);
      }),
      backgroundColor: WidgetStateProperty.resolveWith((states) {
        final isHovered = states.contains(WidgetState.hovered);
        final isFocused = states.contains(WidgetState.focused);
        final isPressed = states.contains(WidgetState.pressed);
        if (variant == _HeroActionVariant.primary) {
          if (isPressed) return const Color(0xFFFFD4BF);
          if (isHovered || isFocused) return const Color(0xFFFFE8DB);
          return const Color(0xFFFFF1E8);
        }
        if (isPressed) return Colors.white.withValues(alpha: 0.2);
        if (isHovered || isFocused) return Colors.white.withValues(alpha: 0.14);
        return Colors.white.withValues(alpha: 0.08);
      }),
      foregroundColor: WidgetStateProperty.resolveWith((states) {
        if (variant == _HeroActionVariant.primary) {
          return ClientVisuals.primaryDark;
        }
        return Colors.white;
      }),
      overlayColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.pressed)) {
          return Colors.black.withValues(alpha: 0.08);
        }
        return null;
      }),
      textStyle: const WidgetStatePropertyAll(
        TextStyle(
          fontSize: 15.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 0,
        ),
      ),
    );

    return ElevatedButton.icon(
      onPressed: onPressed,
      style: style,
      icon: Icon(icon, size: 19),
      label: Text(label),
    );
  }
}

class _SoftCircle extends StatelessWidget {
  const _SoftCircle({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color),
    );
  }
}

