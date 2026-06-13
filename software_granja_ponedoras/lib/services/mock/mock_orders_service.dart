import '../../models/order.dart';
import '../../models/order_detail.dart';

class MockOrdersService {
  final List<Order> _orders = [
    Order(
      id: 1,
      clienteNombre: 'Tienda San Miguel',
      fechaPedido: DateTime.now(),
      fechaEntrega: DateTime.now().add(const Duration(days: 1)),
      horaEntrega: '09:30',
      metodoPago: 'QR',
      estado: 'PENDING',
      total: 420,
      inventarioDescontado: false,
    ),
  ];

  final List<OrderDetail> _details = [
    const OrderDetail(
      id: 1,
      pedidoId: 1,
      categoriaHuevo: 'FIRST',
      tipoUnidad: 'EGG',
      quantity: 120,
      cantidadHuevos: 120,
      precioUnitario: 3.5,
      subtotal: 420,
    ),
  ];

  final Map<String, double> _unitPrices = const {
    'FIRST': 3.5,
    'SECOND': 3.2,
    'THIRD': 3.0,
    'FOURTH': 2.8,
    'FIFTH': 2.6,
    'CRACKED': 2.2,
    'STAINED': 2.1,
    'EXTRA': 3.8,
  };

  Future<List<Order>> fetchOrders() async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    return List<Order>.unmodifiable(_orders);
  }

  Future<Order> createClientOrder({
    required String categoriaHuevo,
    required int quantity,
    required String deliveryAddress,
    required String deliveryReference,
    required String fechaEntrega,
    required String horaEntrega,
    required String metodoPago,
    double? latitude,
    double? longitude,
    String observation = '',
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 450));

    final pedidoId = _orders.length + 1;
    final precioUnitario = _unitPrices[categoriaHuevo] ?? 3.0;
    final subtotal = precioUnitario * quantity;
    final order = Order(
      id: pedidoId,
      clienteNombre: 'Cliente Demo',
      fechaPedido: DateTime.now(),
      fechaEntrega: DateTime.tryParse(fechaEntrega),
      horaEntrega: horaEntrega,
      metodoPago: metodoPago,
      estado: 'PENDING',
      total: subtotal,
      inventarioDescontado: false,
      observation: observation,
    );

    _orders.insert(0, order);
    _details.add(
      OrderDetail(
        id: _details.length + 1,
        pedidoId: pedidoId,
        categoriaHuevo: categoriaHuevo,
        tipoUnidad: 'EGG',
        quantity: quantity,
        cantidadHuevos: quantity,
        precioUnitario: precioUnitario,
        subtotal: subtotal,
      ),
    );

    return order;
  }

  double priceForCategory(String categoria) {
    return _unitPrices[categoria] ?? 3.0;
  }
}

