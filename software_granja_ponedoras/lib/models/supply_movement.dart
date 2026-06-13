class SupplyMovement {
  const SupplyMovement({
    required this.id,
    required this.supply,
    required this.date,
    required this.tipoMovimiento,
    required this.quantity,
    required this.description,
    this.creadoPorId,
    this.creadoEn,
  });

  final int id;
  final int supply;
  final DateTime date;
  final String tipoMovimiento;
  final double quantity;
  final String description;
  final int? creadoPorId;
  final DateTime? creadoEn;

  factory SupplyMovement.fromJson(Map<String, dynamic> json) {
    return SupplyMovement(
      id: (json['id'] as num?)?.toInt() ?? 0,
      supply: (json['insumo_id'] as num?)?.toInt() ?? 0,
      date: DateTime.tryParse(json['fecha']?.toString() ?? '') ?? DateTime.now(),
      tipoMovimiento: json['tipo_movimiento']?.toString() ?? 'IN',
      quantity: _asDouble(json['cantidad']),
      description: json['descripcion']?.toString() ?? '',
      creadoPorId: (json['creado_por_id'] as num?)?.toInt(),
      creadoEn: DateTime.tryParse(json['creado_en']?.toString() ?? ''),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'insumo_id': supply,
      'fecha': _toDateOnly(date),
      'tipo_movimiento': tipoMovimiento,
      'cantidad': quantity,
      'descripcion': description,
      'creado_por_id': creadoPorId,
      'creado_en': creadoEn?.toIso8601String(),
    };
  }

  Map<String, dynamic> toRequestJson() {
    return {
      'insumo_id': supply,
      'fecha': _toDateOnly(date),
      'tipo_movimiento': tipoMovimiento.trim().toUpperCase(),
      'cantidad': quantity,
      'descripcion': description.trim(),
    };
  }

  SupplyMovement copyWith({
    int? id,
    int? supply,
    DateTime? date,
    String? tipoMovimiento,
    double? quantity,
    String? description,
    int? creadoPorId,
    DateTime? creadoEn,
  }) {
    return SupplyMovement(
      id: id ?? this.id,
      supply: supply ?? this.supply,
      date: date ?? this.date,
      tipoMovimiento: tipoMovimiento ?? this.tipoMovimiento,
      quantity: quantity ?? this.quantity,
      description: description ?? this.description,
      creadoPorId: creadoPorId ?? this.creadoPorId,
      creadoEn: creadoEn ?? this.creadoEn,
    );
  }

  static double _asDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  static String _toDateOnly(DateTime value) {
    final mes = value.month.toString().padLeft(2, '0');
    final day = value.day.toString().padLeft(2, '0');
    return '${value.year}-$mes-$day';
  }
}


