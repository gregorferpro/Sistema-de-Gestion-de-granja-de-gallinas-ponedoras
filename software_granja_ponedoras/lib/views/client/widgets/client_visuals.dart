import 'package:flutter/material.dart';

enum ClientStockState { available, lowStock, outOfStock }

class ClientVisuals {
  static const Color primaryDark = Color(0xFF6F0D0D);
  static const Color primary = Color(0xFFA61B1B);
  static const Color primaryStrong = Color(0xFFC62828);
  static const Color accentSoft = Color(0xFFE97B4A);
  static const Color bgLight = Color(0xFFF7F3EE);
  static const Color bgCard = Color(0xFFFFFDFC);
  static const Color textDark = Color(0xFF1F1A17);
  static const Color textSoft = Color(0xFF6E625B);
  static const Color borderSoft = Color(0xFFE8D8CD);
  static const Color success = Color(0xFF2E7D32);
  static const Color warning = Color(0xFFE67E22);
  static const Color danger = Color(0xFFC62828);

  static String eggCategoryLabel(String value) {
    return switch (value.trim().toUpperCase()) {
      'FIRST' => 'Primera',
      'SECOND' => 'Segunda',
      'THIRD' => 'Tercera',
      'FOURTH' => 'Cuarta',
      'FIFTH' => 'Quinta',
      'CRACKED' => 'Picado',
      'STAINED' => 'Manchado',
      'EXTRA' => 'Extra',
      _ => value.trim().isEmpty ? 'Sin categoría' : value.trim(),
    };
  }

  static String orderStatusLabel(String value) {
    return switch (value.trim().toUpperCase()) {
      'PENDING' => 'Pendiente',
      'CONFIRMED' => 'Confirmado',
      'IN_PREPARATION' => 'En preparación',
      'DELIVERED' => 'Entregado',
      'CANCELLED' => 'Cancelado',
      'REJECTED' => 'Rechazado',
      _ => value.trim().isEmpty ? 'Sin estado' : value.trim(),
    };
  }

  static String paymentMethodLabel(String value) {
    return value.trim().toUpperCase() == 'QR' ? 'QR' : 'Efectivo';
  }

  static ClientStockState stockState({
    required int stockActual,
    required int stockMinimo,
  }) {
    if (stockActual <= 0) return ClientStockState.outOfStock;
    if (stockActual <= stockMinimo) return ClientStockState.lowStock;
    return ClientStockState.available;
  }

  static String stockStateLabel(ClientStockState state) {
    return switch (state) {
      ClientStockState.available => 'Disponible',
      ClientStockState.lowStock => 'Stock bajo',
      ClientStockState.outOfStock => 'Sin stock',
    };
  }

  static Color stockStateColor(ClientStockState state) {
    return switch (state) {
      ClientStockState.available => success,
      ClientStockState.lowStock => warning,
      ClientStockState.outOfStock => danger,
    };
  }

  static Color orderStatusColor(String value) {
    return switch (value.trim().toUpperCase()) {
      'PENDING' => warning,
      'CONFIRMED' => success,
      'IN_PREPARATION' => accentSoft,
      'DELIVERED' => success,
      'CANCELLED' => danger,
      'REJECTED' => danger,
      _ => textSoft,
    };
  }
}

