class OrderDetail {
  const OrderDetail({
    required this.id,
    required this.categoriaHuevo,
    required this.tipoUnidad,
    int? cantidad,
    int? quantity,
    required this.cantidadHuevos,
    required this.precioUnitario,
    required this.subtotal,
    this.pedidoId,
  }) : cantidad = cantidad ?? quantity ?? 0;

  final int id;
  final int? pedidoId;
  final String categoriaHuevo;
  final String tipoUnidad;
  final int cantidad;
  final int cantidadHuevos;
  final double precioUnitario;
  final double subtotal;
  int get quantity => cantidad;

  factory OrderDetail.fromJson(Map<String, dynamic> json) {
    return OrderDetail(
      id: (json['id'] as num?)?.toInt() ?? 0,
      pedidoId: (json['pedido_id'] as num?)?.toInt(),
      categoriaHuevo: json['categoria_huevo']?.toString() ?? '',
      tipoUnidad: json['tipo_unidad']?.toString() ?? 'EGG',
      cantidad: (json['cantidad'] as num?)?.toInt() ?? 0,
      cantidadHuevos: (json['cantidad_huevos'] as num?)?.toInt() ?? 0,
      precioUnitario: _toDouble(json['precio_unitario']),
      subtotal: _toDouble(json['subtotal']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      if (pedidoId != null) 'pedido_id': pedidoId,
      'categoria_huevo': categoriaHuevo,
      'tipo_unidad': tipoUnidad,
      'cantidad': cantidad,
      'cantidad_huevos': cantidadHuevos,
      'precio_unitario': precioUnitario,
      'subtotal': subtotal,
    };
  }

  Map<String, dynamic> toRequestJson() {
    return {
      'categoria_huevo': categoriaHuevo,
      'tipo_unidad': tipoUnidad,
      'cantidad': cantidad,
      'precio_unitario': precioUnitario,
    };
  }

  OrderDetail copyWith({
    int? id,
    int? pedidoId,
    String? categoriaHuevo,
    String? tipoUnidad,
    int? cantidad,
    int? cantidadHuevos,
    double? precioUnitario,
    double? subtotal,
  }) {
    return OrderDetail(
      id: id ?? this.id,
      pedidoId: pedidoId ?? this.pedidoId,
      categoriaHuevo: categoriaHuevo ?? this.categoriaHuevo,
      tipoUnidad: tipoUnidad ?? this.tipoUnidad,
      cantidad: cantidad ?? this.cantidad,
      cantidadHuevos: cantidadHuevos ?? this.cantidadHuevos,
      precioUnitario: precioUnitario ?? this.precioUnitario,
      subtotal: subtotal ?? this.subtotal,
    );
  }

  static double _toDouble(dynamic value) {
    if (value == null) return 0;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString()) ?? 0;
  }
}

