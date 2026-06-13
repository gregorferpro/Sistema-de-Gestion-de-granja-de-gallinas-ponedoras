import 'sale_detail.dart';

class Sale {
  const Sale({
    required this.id,
    required this.clienteId,
    required this.clienteNombre,
    required this.fecha,
    required this.metodoPago,
    required this.total,
    required this.origen,
    this.pedidoId,
    this.creadoPorId,
    this.creadoEn,
    this.detalles = const [],
  });

  final int id;
  final int clienteId;
  final String clienteNombre;
  final int? pedidoId;
  final DateTime fecha;
  final String metodoPago;
  final double total;
  final String origen;
  DateTime get date => fecha;
  String get origin => origen;
  final int? creadoPorId;
  final DateTime? creadoEn;
  final List<SaleDetail> detalles;

  factory Sale.fromJson(Map<String, dynamic> json) {
    final detailsJson = json['detalles'];
    return Sale(
      id: (json['id'] as num?)?.toInt() ?? 0,
      clienteId:
          (json['cliente_id'] as num?)?.toInt() ??
          (json['cliente'] as num?)?.toInt() ??
          0,
      clienteNombre: json['cliente_nombre']?.toString() ?? '',
      pedidoId:
          (json['pedido_id'] as num?)?.toInt() ??
          (json['pedido'] as num?)?.toInt() ??
          (json['order'] as num?)?.toInt(),
      fecha: _toDateTime(json['fecha']) ?? DateTime.now(),
      metodoPago: json['metodo_pago']?.toString() ?? 'CASH',
      total: _toDouble(json['total']),
      origen: json['origen']?.toString() ?? json['origin']?.toString() ?? 'DIRECT',
      creadoPorId:
          (json['creado_por_id'] as num?)?.toInt() ??
          (json['creado_por'] as num?)?.toInt(),
      creadoEn: _toDateTime(json['creado_en']),
      detalles: detailsJson is List
          ? detailsJson
                .whereType<Map>()
                .map(
                  (item) =>
                      SaleDetail.fromJson(Map<String, dynamic>.from(item)),
                )
                .toList()
          : const [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'cliente_id': clienteId,
      'cliente_nombre': clienteNombre,
      'pedido_id': pedidoId,
      'fecha': fecha.toIso8601String().split('T').first,
      'metodo_pago': metodoPago,
      'total': total,
      'origen': origen,
      'creado_por_id': creadoPorId,
      'creado_en': creadoEn?.toIso8601String(),
      'detalles': detalles.map((item) => item.toJson()).toList(),
    };
  }

  Map<String, dynamic> toRequestJson() {
    return {
      'cliente_id': clienteId,
      if (pedidoId != null) 'pedido_id': pedidoId,
      'fecha': fecha.toIso8601String().split('T').first,
      'metodo_pago': metodoPago,
      'origen': origen,
      'detalles': detalles.map((item) => item.toRequestJson()).toList(),
    };
  }

  Sale copyWith({
    int? id,
    int? clienteId,
    String? clienteNombre,
    int? pedidoId,
    DateTime? fecha,
    String? metodoPago,
    double? total,
    String? origen,
    int? creadoPorId,
    DateTime? creadoEn,
    List<SaleDetail>? detalles,
  }) {
    return Sale(
      id: id ?? this.id,
      clienteId: clienteId ?? this.clienteId,
      clienteNombre: clienteNombre ?? this.clienteNombre,
      pedidoId: pedidoId ?? this.pedidoId,
      fecha: fecha ?? this.fecha,
      metodoPago: metodoPago ?? this.metodoPago,
      total: total ?? this.total,
      origen: origen ?? this.origen,
      creadoPorId: creadoPorId ?? this.creadoPorId,
      creadoEn: creadoEn ?? this.creadoEn,
      detalles: detalles ?? this.detalles,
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

