import 'package:flutter/material.dart';

class ClientPremiumStyles {
  static const Color bgPrimary = Color(0xFF0C0C0C);
  static const Color bgSecondary = Color(0xFF160404);
  static const Color panelDark = Color(0xFF1A1111);
  static const Color panelSoft = Color(0xFF231515);
  static const Color textMain = Color(0xFFFFF8ED);
  static const Color textMuted = Color(0xFFE1D0C2);
  static const Color eggYellow = Color(0xFFF6C343);
  static const Color premiumRed = Color(0xFFB1121B);
  static const Color premiumRedDeep = Color(0xFF9B111E);
  static const Color brown = Color(0xFF7A3E1D);
  static const Color green = Color(0xFF2E7D32);
  static const Color border = Color(0x33FFF8ED);
  static const Color warning = Color(0xFFF6C343);
  static const Color danger = Color(0xFFCF3A3A);

  static LinearGradient backgroundGradient = const LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [bgPrimary, bgSecondary, Color(0xFF240709)],
    stops: [0, 0.55, 1],
  );

  static LinearGradient heroGradient = const LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xEE0C0C0C), Color(0xCC7A0D15), Color(0xAA160404)],
  );

  static LinearGradient heroOverlayGradient = const LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0xF2101010), Color(0xCB4F1214), Color(0x96160404)],
    stops: [0, 0.5, 1],
  );

  static LinearGradient marqueeGradient = const LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xCCB1121B), Color(0xCC7A3E1D)],
  );

  static LinearGradient accentGradient = const LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [eggYellow, Color(0xFFF7A529)],
  );

  static LinearGradient cardGradient = const LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xE0231515), Color(0xE01A1111)],
  );

  static BoxDecoration panelDecoration({
    Color? color,
    bool elevated = true,
    BorderRadius? radius,
  }) {
    return BoxDecoration(
      color: color ?? panelDark.withValues(alpha: 0.92),
      borderRadius: radius ?? BorderRadius.circular(24),
      border: Border.all(color: border),
      boxShadow: elevated
          ? const [
              BoxShadow(
                color: Color(0x55000000),
                blurRadius: 26,
                offset: Offset(0, 14),
              ),
            ]
          : const [],
    );
  }

  static BoxDecoration glassDecoration({
    BorderRadius? radius,
    bool elevated = true,
  }) {
    return BoxDecoration(
      borderRadius: radius ?? BorderRadius.circular(24),
      border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0x4DFFFFFF), Color(0x14FFFFFF)],
      ),
      boxShadow: elevated
          ? const [
              BoxShadow(
                color: Color(0x30000000),
                blurRadius: 18,
                offset: Offset(0, 12),
              ),
            ]
          : const [],
    );
  }

  static Color stockColor({
    required int stockActual,
    required int stockMinimo,
  }) {
    if (stockActual <= 0) return danger;
    if (stockActual <= stockMinimo) return warning;
    return green;
  }

  static String stockLabel({
    required int stockActual,
    required int stockMinimo,
  }) {
    if (stockActual <= 0) return 'Agotado';
    if (stockActual <= stockMinimo) return 'Poco stock';
    return 'Disponible';
  }

  static Color statusColor(String status) {
    return switch (status.trim().toUpperCase()) {
      'PENDING' => warning,
      'CONFIRMED' => green,
      'IN_PREPARATION' => brown,
      'DELIVERED' => green,
      'CANCELLED' => danger,
      'REJECTED' => danger,
      _ => textMuted,
    };
  }
}
