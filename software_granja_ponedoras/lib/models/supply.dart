class Supply {
  const Supply({
    required this.id,
    required this.nombre,
    required this.categoria,
    required this.unit,
    required this.stockActual,
    required this.stockMinimo,
    this.stockBajo = false,
    this.creadoEn,
    this.actualizadoEn,
  });

  final int id;
  final String nombre;
  final String categoria;
  final String unit;
  final double stockActual;
  final double stockMinimo;
  final bool stockBajo;
  final DateTime? creadoEn;
  final DateTime? actualizadoEn;

  factory Supply.fromJson(Map<String, dynamic> json) {
    return Supply(
      id: (json['id'] as num?)?.toInt() ?? 0,
      nombre: json['nombre']?.toString() ?? '',
      categoria: json['categoria']?.toString() ?? '',
      unit: json['unidad']?.toString() ?? '',
      stockActual: _asDouble(json['stock_actual']),
      stockMinimo: _asDouble(json['stock_minimo']),
      stockBajo: _asBool(json['is_low_stock']),
      creadoEn: DateTime.tryParse(json['creado_en']?.toString() ?? ''),
      actualizadoEn: DateTime.tryParse(json['actualizado_en']?.toString() ?? ''),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nombre': nombre,
      'categoria': categoria,
      'unidad': unit,
      'stock_actual': stockActual,
      'stock_minimo': stockMinimo,
      'is_low_stock': stockBajo,
      'creado_en': creadoEn?.toIso8601String(),
      'actualizado_en': actualizadoEn?.toIso8601String(),
    };
  }

  Map<String, dynamic> toRequestJson() {
    return {
      'nombre': nombre.trim(),
      'categoria': categoria.trim(),
      'unidad': unit.trim(),
      'stock_actual': stockActual,
      'stock_minimo': stockMinimo,
    };
  }

  Supply copyWith({
    int? id,
    String? nombre,
    String? categoria,
    String? unit,
    double? stockActual,
    double? stockMinimo,
    bool? stockBajo,
    DateTime? creadoEn,
    DateTime? actualizadoEn,
  }) {
    return Supply(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      categoria: categoria ?? this.categoria,
      unit: unit ?? this.unit,
      stockActual: stockActual ?? this.stockActual,
      stockMinimo: stockMinimo ?? this.stockMinimo,
      stockBajo: stockBajo ?? this.stockBajo,
      creadoEn: creadoEn ?? this.creadoEn,
      actualizadoEn: actualizadoEn ?? this.actualizadoEn,
    );
  }

  static bool _asBool(dynamic value) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    final normalized = value?.toString().trim().toLowerCase();
    return normalized == 'true' || normalized == '1';
  }

  static double _asDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }
}

