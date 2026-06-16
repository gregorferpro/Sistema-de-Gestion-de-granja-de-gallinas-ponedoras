import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import 'custom_text_field.dart';

class RegistrationLocationPicker extends StatelessWidget {
  const RegistrationLocationPicker({
    required this.addressController,
    required this.referenceController,
    required this.showMapSelector,
    required this.selectedMapLocation,
    required this.onToggleMapSelector,
    required this.onMapTap,
    super.key,
  });

  static const LatLng defaultCenter = LatLng(-17.7833, -63.1821);

  final TextEditingController addressController;
  final TextEditingController referenceController;
  final bool showMapSelector;
  final LatLng? selectedMapLocation;
  final VoidCallback onToggleMapSelector;
  final ValueChanged<LatLng> onMapTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFDF8F3),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFEBD8CD)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Ubicación de entrega',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Guarda la dirección donde el administrador debe llevar el pedido.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: const Color(0xFF6F625C),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          CustomTextField(
            label: 'Dirección',
            controller: addressController,
            prefixIcon: Icons.location_on_outlined,
          ),
          const SizedBox(height: 12),
          CustomTextField(
            label: 'Referencia (opcional)',
            controller: referenceController,
            prefixIcon: Icons.signpost_outlined,
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onToggleMapSelector,
              icon: Icon(
                showMapSelector ? Icons.layers_clear_rounded : Icons.map_outlined,
              ),
              label: Text(
                showMapSelector ? 'Ocultar mapa' : 'Marcar ubicación en mapa',
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            selectedMapLocation == null
                ? 'Si quieres mayor precisión, marca el punto en el mapa.'
                : 'Punto marcado: ${selectedMapLocation!.latitude.toStringAsFixed(6)}, ${selectedMapLocation!.longitude.toStringAsFixed(6)}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: const Color(0xFF6F625C),
              fontWeight: FontWeight.w700,
            ),
          ),
          if (showMapSelector) ...[
            const SizedBox(height: 12),
            Container(
              height: 260,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFEBD8CD)),
              ),
              child: FlutterMap(
                options: MapOptions(
                  initialCenter: selectedMapLocation ?? defaultCenter,
                  initialZoom: 13,
                  onTap: (_, point) => onMapTap(point),
                ),
                children: [
                  TileLayer(
                    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.example.software_granja_ponedoras',
                  ),
                  MarkerLayer(
                    markers: [
                      if (selectedMapLocation != null)
                        Marker(
                          point: selectedMapLocation!,
                          width: 44,
                          height: 44,
                          child: const Icon(
                            Icons.location_on_rounded,
                            color: Color(0xFFB51F17),
                            size: 42,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
