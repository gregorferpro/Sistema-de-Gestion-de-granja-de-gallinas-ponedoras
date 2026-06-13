import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/cart_item.dart';
import '../models/egg_inventory.dart';

class CartController extends ChangeNotifier {
  static const String _cartItemsKey = 'public_cart_items_v2';

  List<CartItem> _items = const [];
  bool _isReady = false;

  List<CartItem> get items => _items;
  bool get isReady => _isReady;
  bool get isEmpty => _items.isEmpty;
  int get totalItems => _items.fold(0, (sum, item) => sum + item.quantity);
  int get totalEggs => _items.fold(0, (sum, item) => sum + item.eggsEquivalent);
  double get totalAmount => _items.fold(0, (sum, item) => sum + item.subtotal);

  Future<void> loadCart() async {
    final prefs = await _safePreferences();
    if (prefs == null) {
      _isReady = true;
      notifyListeners();
      return;
    }

    final raw = prefs.getString(_cartItemsKey);
    if (raw == null || raw.trim().isEmpty) {
      _items = const [];
      _isReady = true;
      notifyListeners();
      return;
    }

    try {
      final parsed = jsonDecode(raw);
      if (parsed is List) {
        _items = parsed
            .whereType<Map>()
            .map((item) => CartItem.fromJson(Map<String, dynamic>.from(item)))
            .where((item) => item.quantity > 0)
            .toList();
      } else {
        _items = const [];
      }
    } catch (_) {
      _items = const [];
    }

    _isReady = true;
    notifyListeners();
  }

  Future<void> addProduct(
    EggInventory product, {
    int quantity = 1,
    String tipoUnidad = 'MAPLE',
  }) async {
    final normalizedUnit = _normalizeUnitType(tipoUnidad);
    final normalizedCategory = product.categoria.trim().toUpperCase();
    final maxQuantity = _maxQuantityFor(product, normalizedUnit);
    if (maxQuantity <= 0) return;

    final currentIndex = _items.indexWhere(
      (item) =>
          item.categoria.trim().toUpperCase() == normalizedCategory &&
          item.tipoUnidad == normalizedUnit,
    );

    if (currentIndex >= 0) {
      final current = _items[currentIndex];
      final nextQuantity = (current.quantity + quantity).clamp(1, maxQuantity);
      _items = [
        ..._items.take(currentIndex),
        current.copyWith(
          quantity: nextQuantity,
          precioUnitario: _priceForUnit(product, normalizedUnit),
          availableStockEggs: product.stockActual,
          maxQuantity: maxQuantity,
          precioPublico: product.precioPublico,
          precioPorMaple: product.precioPorMaple,
          precioPorPaquete: product.precioPorPaquete,
          description: product.description,
          categoriaHuevoLabel: product.categoriaHuevoLabel,
        ),
        ..._items.skip(currentIndex + 1),
      ];
    } else {
      final safeQuantity = quantity.clamp(1, maxQuantity);
      _items = [
        ..._items,
        CartItem(
          categoria: normalizedCategory,
          categoriaHuevoLabel: product.categoriaHuevoLabel,
          tipoUnidad: normalizedUnit,
          quantity: safeQuantity,
          precioUnitario: _priceForUnit(product, normalizedUnit),
          availableStockEggs: product.stockActual,
          maxQuantity: maxQuantity,
          precioPublico: product.precioPublico,
          precioPorMaple: product.precioPorMaple,
          precioPorPaquete: product.precioPorPaquete,
          description: product.description,
        ),
      ];
    }

    await _persist();
    notifyListeners();
  }

  Future<void> changeUnitType(
    String categoria, {
    required String fromUnit,
    required String toUnit,
  }) async {
    final normalizedCategory = categoria.trim().toUpperCase();
    final normalizedFromUnit = _normalizeUnitType(fromUnit);
    final normalizedToUnit = _normalizeUnitType(toUnit);
    if (normalizedFromUnit == normalizedToUnit) return;

    final currentIndex = _items.indexWhere(
      (item) =>
          item.categoria.trim().toUpperCase() == normalizedCategory &&
          item.tipoUnidad == normalizedFromUnit,
    );
    if (currentIndex < 0) return;

    final current = _items[currentIndex];
    final maxQuantity = _maxQuantityForStock(
      stockEggs: current.availableStockEggs,
      tipoUnidad: normalizedToUnit,
    );
    if (maxQuantity <= 0) return;

    final replacement = current.copyWith(
      tipoUnidad: normalizedToUnit,
      quantity: current.quantity.clamp(1, maxQuantity),
      maxQuantity: maxQuantity,
      precioUnitario: _priceForItem(current, normalizedToUnit),
    );

    final existingIndex = _items.indexWhere(
      (item) =>
          item.categoria.trim().toUpperCase() == normalizedCategory &&
          item.tipoUnidad == normalizedToUnit,
    );

    if (existingIndex >= 0) {
      final existing = _items[existingIndex];
      final mergedMax = existing.maxQuantity;
      final mergedQuantity = (existing.quantity + replacement.quantity).clamp(
        1,
        mergedMax,
      );
      final merged = existing.copyWith(
        quantity: mergedQuantity,
        precioUnitario: replacement.precioUnitario,
        maxQuantity: mergedMax,
      );

      _items = _items
          .asMap()
          .entries
          .where(
            (entry) => entry.key != currentIndex && entry.key != existingIndex,
          )
          .map((entry) => entry.value)
          .toList()
        ..add(merged);
    } else {
      _items = [
        ..._items.take(currentIndex),
        replacement,
        ..._items.skip(currentIndex + 1),
      ];
    }

    await _persist();
    notifyListeners();
  }

  Future<void> addProductFromQuery({
    required EggInventory product,
    String tipoUnidad = 'MAPLE',
    int quantity = 1,
  }) async {
    await addProduct(product, quantity: quantity, tipoUnidad: tipoUnidad);
  }

  Future<void> changeQuantity(
    String categoria,
    int nextQuantity, {
    String? tipoUnidad,
  }) async {
    final normalizedCategory = categoria.trim().toUpperCase();
    final normalizedUnit = tipoUnidad == null
        ? null
        : _normalizeUnitType(tipoUnidad);
    final currentIndex = _items.indexWhere(
      (item) =>
          item.categoria.trim().toUpperCase() == normalizedCategory &&
          (normalizedUnit == null || item.tipoUnidad == normalizedUnit),
    );
    if (currentIndex < 0) return;

    final current = _items[currentIndex];
    if (nextQuantity <= 0) {
      await removeItem(categoria, tipoUnidad: tipoUnidad);
      return;
    }

    final clamped = nextQuantity.clamp(1, current.maxQuantity);
    _items = [
      ..._items.take(currentIndex),
      current.copyWith(quantity: clamped),
      ..._items.skip(currentIndex + 1),
    ];
    await _persist();
    notifyListeners();
  }

  Future<void> removeItem(String categoria, {String? tipoUnidad}) async {
    final normalizedCategory = categoria.trim().toUpperCase();
    final normalizedUnit = tipoUnidad == null
        ? null
        : _normalizeUnitType(tipoUnidad);
    _items = _items
        .where(
          (item) =>
              item.categoria.trim().toUpperCase() != normalizedCategory ||
              (normalizedUnit != null && item.tipoUnidad != normalizedUnit),
        )
        .toList();
    await _persist();
    notifyListeners();
  }

  Future<void> clearCart() async {
    _items = const [];
    await _persist();
    notifyListeners();
  }

  Future<void> _persist() async {
    final prefs = await _safePreferences();
    if (prefs == null) return;
    final encoded = jsonEncode(_items.map((item) => item.toJson()).toList());
    await prefs.setString(_cartItemsKey, encoded);
  }

  int _maxQuantityFor(EggInventory product, String tipoUnidad) {
    if (tipoUnidad == 'PACKAGE') {
      return product.maxPackagesAllowed;
    }
    return product.maxMaplesAllowed;
  }

  double _priceForUnit(EggInventory product, String tipoUnidad) {
    if (tipoUnidad == 'PACKAGE') {
      return product.precioPorPaquete;
    }
    return product.precioPorMaple;
  }

  int _maxQuantityForStock({required int stockEggs, required String tipoUnidad}) {
    if (tipoUnidad == 'PACKAGE') {
      final available = stockEggs ~/ EggInventory.eggsPerPackage;
      return available.clamp(0, EggInventory.maxPackagesPerOrder);
    }
    final available = stockEggs ~/ EggInventory.eggsPerMaple;
    return available.clamp(0, EggInventory.maxMaplesPerOrder);
  }

  double _priceForItem(CartItem item, String tipoUnidad) {
    if (tipoUnidad == 'PACKAGE') {
      return item.precioPorPaquete;
    }
    return item.precioPorMaple;
  }

  String _normalizeUnitType(String raw) {
    final normalized = raw.trim().toUpperCase();
    if (normalized == 'PACKAGE' || normalized == 'PAQUETE') {
      return 'PACKAGE';
    }
    return 'MAPLE';
  }

  Future<SharedPreferences?> _safePreferences() async {
    try {
      return await SharedPreferences.getInstance();
    } catch (_) {
      return null;
    }
  }
}

