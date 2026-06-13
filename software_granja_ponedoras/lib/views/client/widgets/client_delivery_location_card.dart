import 'package:flutter/material.dart';

import '../../../models/delivery_location.dart';
import 'client_visuals.dart';

class ClientDeliveryLocationCard extends StatelessWidget {
  const ClientDeliveryLocationCard({
    required this.location,
    required this.onUpdateLocation,
    super.key,
  });

  final DeliveryLocation? location;
  final VoidCallback onUpdateLocation;

  @override
  Widget build(BuildContext context) {
    final hasLocation = location != null && location!.direccion.trim().isNotEmpty;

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
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: ClientVisuals.primary.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.location_on_outlined,
              color: ClientVisuals.primaryDark,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ubicación de entrega',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: ClientVisuals.textDark,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0,
                  ),
                ),
                const SizedBox(height: 6),
                if (hasLocation) ...[
                  Text(
                    location!.direccion.trim(),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: ClientVisuals.textDark,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0,
                    ),
                  ),
                  if (location!.reference.trim().isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      'Referencia: ${location!.reference.trim()}',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: ClientVisuals.textSoft,
                        letterSpacing: 0,
                      ),
                    ),
                  ],
                  if (location!.latitude != null &&
                      location!.longitude != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      'Coord: ${location!.latitude!.toStringAsFixed(6)}, ${location!.longitude!.toStringAsFixed(6)}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: ClientVisuals.textSoft,
                        letterSpacing: 0,
                      ),
                    ),
                  ],
                ] else
                  Text(
                    'Todavia no registraste una dirección de entrega. Puedes hacerlo desde Crear pedido.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: ClientVisuals.textSoft,
                      letterSpacing: 0,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          OutlinedButton.icon(
            onPressed: onUpdateLocation,
            icon: const Icon(Icons.edit_location_alt_rounded, size: 18),
            label: const Text('Actualizar'),
            style: OutlinedButton.styleFrom(
              foregroundColor: ClientVisuals.primaryDark,
              side: const BorderSide(color: ClientVisuals.borderSoft),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

