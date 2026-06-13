import 'delivery_location.dart';
import 'order_detail.dart';

class Order {
  const Order({
    required this.id,
    required this.clienteNombre,
    required this.fechaPedido,
    required this.metodoPago,
    required this.estado,
    required this.total,
    required this.inventarioDescontado,
    this.clienteId,
    this.fechaEntrega,
    this.horaEntrega,
    String? observacion,
    String? observation,
    this.ubicacionEntrega,
    this.detalles = const [],
    this.creadoEn,
    this.actualizadoEn,
  }) : observacion = observacion ?? observation ?? '';

  final int id;
  final int? clienteId;
  final String clienteNombre;
  final DateTime fechaPedido;
  final DateTime? fechaEntrega;
  final String? horaEntrega;
  final String metodoPago;
  final String estado;
  final double total;
  final String observacion;
  String get observation => observacion;
  final bool inventarioDescontado;
  final DeliveryLocation? ubicacionEntrega;
  final List<OrderDetail> detalles;
  final DateTime? creadoEn;
  final DateTime? actualizadoEn;

  factory Order.fromJson(Map<String, dynamic> json) {
    final detailsJson = json['detalles'];
    final deliveryLocationJson = json['ubicacion_entrega'];

    return Order(
      id: (json['id'] as num?)?.toInt() ?? 0,
      clienteId:
          (json['cliente_id'] as num?)?.toInt() ??
          (json['cliente'] as num?)?.toInt(),
      clienteNombre: json['cliente_nombre']?.toString() ?? '',
      fechaPedido: _toDateTime(json['fecha_pedido']) ?? DateTime.now(),
      fechaEntrega: _toDateTime(json['fecha_entrega']),
      horaEntrega: json['hora_entrega']?.toString(),
      metodoPago: json['metodo_pago']?.toString() ?? 'CASH',
      estado: json['estado']?.toString() ?? 'PENDING',
      total: _toDouble(json['total']),
      observacion: json['observacion']?.toString() ?? '',
      inventarioDescontado: json['inventario_descontado'] as bool? ?? false,
      ubicacionEntrega: deliveryLocationJson is Map<String, dynamic>
          ? DeliveryLocation.fromJson(deliveryLocationJson)
          : deliveryLocationJson is Map
          ? DeliveryLocation.fromJson(
              Map<String, dynamic>.from(deliveryLocationJson),
            )
          : null,
      detalles: detailsJson is List
          ? detailsJson
                .whereType<Map>()
                .map(
                  (item) =>
                      OrderDetail.fromJson(Map<String, dynamic>.from(item)),
                )
                .toList()
          : const [],
      creadoEn: _toDateTime(json['creado_en']),
      actualizadoEn: _toDateTime(json['actualizado_en']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      if (clienteId != null) 'cliente_id': clienteId,
      'cliente_nombre': clienteNombre,
      'fecha_pedido': fechaPedido.toIso8601String().split('T').first,
      'fecha_entrega': fechaEntrega?.toIso8601String().split('T').first,
      'hora_entrega': horaEntrega,
      'metodo_pago': metodoPago,
      'estado': estado,
      'total': total,
      'observacion': observacion,
      'inventario_descontado': inventarioDescontado,
      'ubicacion_entrega': ubicacionEntrega?.toJson(),
      'detalles': detalles.map((item) => item.toJson()).toList(),
      'creado_en': creadoEn?.toIso8601String(),
      'actualizado_en': actualizadoEn?.toIso8601String(),
    };
  }

  Order copyWith({
    int? id,
    int? clienteId,
    String? clienteNombre,
    DateTime? fechaPedido,
    DateTime? fechaEntrega,
    String? horaEntrega,
    String? metodoPago,
    String? estado,
    double? total,
    String? observacion,
    bool? inventarioDescontado,
    DeliveryLocation? ubicacionEntrega,
    List<OrderDetail>? detalles,
    DateTime? creadoEn,
    DateTime? actualizadoEn,
  }) {
    return Order(
      id: id ?? this.id,
      clienteId: clienteId ?? this.clienteId,
      clienteNombre: clienteNombre ?? this.clienteNombre,
      fechaPedido: fechaPedido ?? this.fechaPedido,
      fechaEntrega: fechaEntrega ?? this.fechaEntrega,
      horaEntrega: horaEntrega ?? this.horaEntrega,
      metodoPago: metodoPago ?? this.metodoPago,
      estado: estado ?? this.estado,
      total: total ?? this.total,
      observacion: observacion ?? this.observacion,
      inventarioDescontado: inventarioDescontado ?? this.inventarioDescontado,
      ubicacionEntrega: ubicacionEntrega ?? this.ubicacionEntrega,
      detalles: detalles ?? this.detalles,
      creadoEn: creadoEn ?? this.creadoEn,
      actualizadoEn: actualizadoEn ?? this.actualizadoEn,
    );
  }

  static double _toDouble(dynamic value) {
    if (value == null) return 0;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString()) ?? 0;
  }

  static DateTime? _toDateTime(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString());
  }
}

