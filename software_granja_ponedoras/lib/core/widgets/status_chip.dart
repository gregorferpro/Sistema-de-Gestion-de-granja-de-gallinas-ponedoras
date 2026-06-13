import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class StatusChip extends StatelessWidget {
  const StatusChip({required this.label, super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    final normalized = label.trim().toUpperCase();
    final displayLabel = _displayLabel(normalized);
    final color = switch (normalized) {
      'ACTIVE' || 'CONFIRMED' || 'DELIVERED' || 'NORMAL' => AppTheme.warmBrown,
      'PENDING' || 'IN_PREPARATION' || 'PAUSED' => AppTheme.softYellow,
      'CRITICAL' || 'CANCELLED' || 'INACTIVE' || 'REJECTED' => AppTheme.danger,
      _ => AppTheme.textMuted,
    };

    return Chip(
      label: Text(
        displayLabel,
        style: TextStyle(
          color: normalized == 'PENDING' ? AppTheme.textDark : Colors.white,
          fontWeight: FontWeight.w700,
        ),
      ),
      backgroundColor: color,
      side: BorderSide.none,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    );
  }

  String _displayLabel(String value) {
    return switch (value) {
      'SUPERUSER' => 'Superusuario',
      'OPERATOR' => 'Operador',
      'CLIENT' => 'Cliente',
      'DISTRIBUTOR' => 'Distribuidor',
      'STORE' => 'Tienda',
      'FINAL_CONSUMER' => 'Consumidor final',
      'DEVELOPMENT' => 'Desarrollo',
      'PRODUCTION' => 'Producción',
      'ACTIVE' => 'Activo',
      'PAUSED' => 'En pausa',
      'FINISHED' => 'Finalizado',
      'CASH' => 'Efectivo',
      'QR' => 'QR',
      'PENDING' => 'Pendiente',
      'CONFIRMED' => 'Confirmado',
      'IN_PREPARATION' => 'En preparación',
      'DELIVERED' => 'Entregado',
      'CANCELLED' => 'Cancelado',
      'REJECTED' => 'Rechazado',
      'FIRST' => 'Primera',
      'SECOND' => 'Segunda',
      'THIRD' => 'Tercera',
      'FOURTH' => 'Cuarta',
      'FIFTH' => 'Quinta',
      'CRACKED' => 'Picado',
      'STAINED' => 'Manchado',
      'EXTRA' => 'Extra',
      _ => value,
    };
  }
}
