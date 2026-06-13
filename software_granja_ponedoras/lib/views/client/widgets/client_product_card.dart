import 'package:flutter/material.dart';

import '../../../core/utils/egg_category_images.dart';
import '../../../models/egg_inventory.dart';
import 'client_visuals.dart';

class ClientProductCard extends StatefulWidget {
  const ClientProductCard({
    required this.product,
    required this.onRequest,
    super.key,
  });

  final EggInventory product;
  final VoidCallback onRequest;

  @override
  State<ClientProductCard> createState() => _ClientProductCardState();
}

class _ClientProductCardState extends State<ClientProductCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final stockState = ClientVisuals.stockState(
      stockActual: widget.product.stockActual,
      stockMinimo: widget.product.stockMinimo,
    );
    final stateColor = ClientVisuals.stockStateColor(stockState);
    final stateLabel = widget.product.estadoLabel.isEmpty
        ? ClientVisuals.stockStateLabel(stockState)
        : widget.product.estadoLabel;
    final canRequest = widget.product.disponible;
    final imagePath = eggCategoryImage(
      '${widget.product.categoria} ${widget.product.categoriaHuevoLabel}',
    );
    final isDesktop = MediaQuery.sizeOf(context).width >= 900;
    final imageHeight = isDesktop ? 156.0 : 140.0;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        transform: Matrix4.translationValues(0.0, _hovered ? -4.0 : 0.0, 0.0),
        decoration: BoxDecoration(
          color: ClientVisuals.bgCard,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: ClientVisuals.borderSoft),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: _hovered ? 0.14 : 0.09),
              blurRadius: _hovered ? 18 : 12,
              offset: Offset(0, _hovered ? 10 : 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Stack(
                children: [
                  Image.asset(
                    imagePath,
                    height: imageHeight,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        height: imageHeight,
                        color: const Color(0xFFF8F0EA),
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.egg_alt_rounded,
                          size: 48,
                          color: Color(0xFFC97A2C),
                        ),
                      );
                    },
                  ),
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.04),
                            Colors.black.withValues(alpha: 0.18),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 10,
                    top: 10,
                    child: _StockBadge(label: stateLabel, color: stateColor),
                  ),
                ],
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Huevo ${ClientVisuals.eggCategoryLabel(widget.product.categoria)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              color: ClientVisuals.textDark,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0,
                            ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Stock: ${widget.product.availableMaples} maples | ${widget.product.availablePackages} paquetes',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: ClientVisuals.textSoft,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${widget.product.stockActual} huevos disponibles',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: ClientVisuals.textSoft,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Bs ${widget.product.precioPorMaple.toStringAsFixed(2)} / maple',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: ClientVisuals.primaryStrong,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        'Bs ${widget.product.precioPorPaquete.toStringAsFixed(2)} / paquete',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: ClientVisuals.textDark,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Spacer(),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: canRequest ? widget.onRequest : null,
                          icon: const Icon(
                            Icons.shopping_cart_checkout_rounded,
                            size: 18,
                          ),
                          label: Text(canRequest ? 'Solicitar' : 'Sin stock'),
                          style: ButtonStyle(
                            minimumSize: const WidgetStatePropertyAll(
                              Size(double.infinity, 46),
                            ),
                            shape: WidgetStatePropertyAll(
                              RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            side: WidgetStateProperty.resolveWith((states) {
                              if (states.contains(WidgetState.disabled)) {
                                return BorderSide(
                                  color: ClientVisuals.borderSoft.withValues(
                                    alpha: 0.65,
                                  ),
                                );
                              }
                              return BorderSide(
                                color: ClientVisuals.primaryStrong,
                                width: 1.1,
                              );
                            }),
                            backgroundColor: WidgetStateProperty.resolveWith((
                              states,
                            ) {
                              if (states.contains(WidgetState.disabled)) {
                                return ClientVisuals.bgLight;
                              }
                              if (states.contains(WidgetState.pressed)) {
                                return const Color(0xFFB11E1E);
                              }
                              if (states.contains(WidgetState.hovered)) {
                                return const Color(0xFFD53333);
                              }
                              return ClientVisuals.primaryStrong;
                            }),
                            foregroundColor: WidgetStateProperty.resolveWith((
                              states,
                            ) {
                              if (states.contains(WidgetState.disabled)) {
                                return ClientVisuals.textSoft;
                              }
                              return Colors.white;
                            }),
                            textStyle: const WidgetStatePropertyAll(
                              TextStyle(
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0,
                              ),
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
        ),
      ),
    );
  }
}

class _StockBadge extends StatelessWidget {
  const _StockBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.35)),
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

