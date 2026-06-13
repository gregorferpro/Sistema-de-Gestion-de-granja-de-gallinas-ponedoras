class SaleDetail {
  const SaleDetail({
    required this.id,
    required this.categoriaHuevo,
    int? cantidad,
    int? quantity,
    required this.precioUnitario,
    required this.subtotal,
    this.ventaId,
  }) : cantidad = cantidad ?? quantity ?? 0;

  final int id;
  final int? ventaId;
  final String categoriaHuevo;
  final int cantidad;
  final double precioUnitario;
  final double subtotal;
  int get quantity => cantidad;

  factory SaleDetail.fromJson(Map<String, dynamic> json) {
    return SaleDetail(
      id: (json['id'] as num?)?.toInt() ?? 0,
      ventaId: (json['venta_id'] as num?)?.toInt(),
      categoriaHuevo: json['categoria_huevo']?.toString() ?? '',
      cantidad: (json['cantidad'] as num?)?.toInt() ?? 0,
      precioUnitario: _toDouble(json['precio_unitario']),
      subtotal: _toDouble(json['subtotal']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      if (ventaId != null) 'venta_id': ventaId,
      'categoria_huevo': categoriaHuevo,
      'cantidad': cantidad,
      'precio_unitario': precioUnitario,
      'subtotal': subtotal,
    };
  }

  Map<String, dynamic> toRequestJson() {
    return {
      'categoria_huevo': categoriaHuevo,
      'cantidad': cantidad,
      'precio_unitario': precioUnitario,
    };
  }

  SaleDetail copyWith({
    int? id,
    int? ventaId,
    String? categoriaHuevo,
    int? cantidad,
    double? precioUnitario,
    double? subtotal,
  }) {
    return SaleDetail(
      id: id ?? this.id,
      ventaId: ventaId ?? this.ventaId,
      categoriaHuevo: categoriaHuevo ?? this.categoriaHuevo,
      cantidad: cantidad ?? this.cantidad,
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

