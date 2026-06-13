import 'package:flutter/foundation.dart';

import '../models/cart_item.dart';
import '../models/order.dart';
import '../services/api/api_client.dart';
import '../services/api/orders_api_service.dart';

class OrdersController extends ChangeNotifier {
  OrdersController(this._ordersApiService);

  final OrdersApiService _ordersApiService;

  static const Map<String, double> _unitPrices = {
    'FIRST': 3.5,
    'SECOND': 3.2,
    'THIRD': 3.0,
    'FOURTH': 2.8,
    'FIFTH': 2.6,
    'CRACKED': 2.2,
    'STAINED': 2.1,
    'EXTRA': 3.8,
  };

  List<Order> _orders = const [];
  bool _isLoading = false;
  bool _isSavingAction = false;
  String? _errorMessage;
  String _search = '';
  String _statusFilter = '';

  List<Order> get orders => _orders;
  bool get isLoading => _isLoading;
  bool get isSavingAction => _isSavingAction;
  String? get errorMessage => _errorMessage;
  String get search => _search;
  String get statusFilter => _statusFilter;

  Future<void> loadOrders({String search = '', String estado = ''}) async {
    _search = search;
    _statusFilter = estado;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _orders = await _ordersApiService.getOrders(
        search: _search,
        estado: _statusFilter,
        ordering: '-created_at',
      );
    } on ApiException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'No se pudo conectar con el servidor';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refresh() {
    return loadOrders(search: _search, estado: _statusFilter);
  }

  Future<bool> cancelOrder(int pedidoId, {required String comentario}) {
    return _runOrderStatusAction(
      pedidoId: pedidoId,
      action: 'cancel',
      body: {'comentario': comentario.trim()},
    );
  }

  Future<bool> confirmOrder(int pedidoId) {
    return _runOrderStatusAction(pedidoId: pedidoId, action: 'confirm');
  }

  Future<bool> prepareOrder(int pedidoId) {
    return _runOrderStatusAction(pedidoId: pedidoId, action: 'prepare');
  }

  Future<bool> deliverOrder(int pedidoId) {
    return _runOrderStatusAction(pedidoId: pedidoId, action: 'deliver');
  }

  Future<bool> rejectOrder(int pedidoId, {required String comentario}) {
    return _runOrderStatusAction(
      pedidoId: pedidoId,
      action: 'reject',
      body: {'comentario': comentario.trim()},
    );
  }

  Future<Order?> createClientOrder({
    required String categoriaHuevo,
    required int quantity,
    String tipoUnidad = 'MAPLE',
    required String deliveryAddress,
    required String deliveryReference,
    required String fechaEntrega,
    required String horaEntrega,
    required String metodoPago,
    int? ubicacionEntregaId,
    double? precioUnitario,
    double? latitude,
    double? longitude,
    String observation = '',
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final order = await _ordersApiService.createClientOrder(
        categoriaHuevo: categoriaHuevo,
        quantity: quantity,
        precioUnitario: precioUnitario ?? priceForCategory(categoriaHuevo),
        tipoUnidad: tipoUnidad,
        metodoPago: metodoPago,
        fechaEntrega: fechaEntrega,
        horaEntrega: horaEntrega,
        ubicacionEntregaId: ubicacionEntregaId,
        deliveryAddress: deliveryAddress,
        deliveryReference: deliveryReference,
        latitude: latitude,
        longitude: longitude,
        observation: observation,
      );
      _orders = [order, ..._orders];
      return order;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return null;
    } catch (_) {
      _errorMessage = 'No se pudo conectar con el servidor';
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<Order?> createClientOrderFromCart({
    required List<CartItem> items,
    required String deliveryAddress,
    required String deliveryReference,
    required String fechaEntrega,
    required String horaEntrega,
    required String metodoPago,
    int? ubicacionEntregaId,
    double? latitude,
    double? longitude,
    String observation = '',
  }) async {
    if (items.isEmpty) {
      _errorMessage = 'El carrito está vacío';
      notifyListeners();
      return null;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final order = await _ordersApiService.createClientOrderFromCart(
        items: items,
        metodoPago: metodoPago,
        fechaEntrega: fechaEntrega,
        horaEntrega: horaEntrega,
        ubicacionEntregaId: ubicacionEntregaId,
        deliveryAddress: deliveryAddress,
        deliveryReference: deliveryReference,
        latitude: latitude,
        longitude: longitude,
        observation: observation,
      );
      _orders = [order, ..._orders];
      return order;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return null;
    } catch (_) {
      _errorMessage = 'No se pudo conectar con el servidor';
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  double priceForCategory(String categoria) {
    return _unitPrices[categoria.toUpperCase()] ?? 3.0;
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  Future<bool> _runOrderStatusAction({
    required int pedidoId,
    required String action,
    Map<String, dynamic>? body,
  }) async {
    _isSavingAction = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final updated = await _ordersApiService.updateOrderStatus(
        pedidoId: pedidoId,
        action: action,
        body: body,
      );
      _orders = _orders
          .map((item) => item.id == updated.id ? updated : item)
          .toList();
      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return false;
    } catch (_) {
      _errorMessage = 'No se pudo actualizar el estado del pedido';
      return false;
    } finally {
      _isSavingAction = false;
      notifyListeners();
    }
  }
}
