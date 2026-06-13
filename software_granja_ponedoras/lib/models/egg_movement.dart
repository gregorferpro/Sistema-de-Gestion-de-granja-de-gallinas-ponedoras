class EggMovement {
  const EggMovement({
    required this.id,
    required this.date,
    required this.tipoMovimiento,
    required this.categoria,
    required this.quantity,
    required this.description,
    required this.origen,
    this.creadoPorId,
    this.creadoEn,
  });

  final int id;
  final DateTime date;
  final String tipoMovimiento;
  final String categoria;
  final int quantity;
  final String description;
  final String origen;
  final int? creadoPorId;
  final DateTime? creadoEn;

  factory EggMovement.fromJson(Map<String, dynamic> json) {
    return EggMovement(
      id: (json['id'] as num?)?.toInt() ?? 0,
      date: DateTime.tryParse(json['fecha']?.toString() ?? '') ?? DateTime.now(),
      tipoMovimiento: json['tipo_movimiento']?.toString() ?? 'IN',
      categoria: json['categoria_huevo']?.toString() ?? '',
      quantity: (json['cantidad'] as num?)?.toInt() ?? 0,
      description: json['descripcion']?.toString() ?? '',
      origen: json['origen']?.toString() ?? 'MANUAL',
      creadoPorId: (json['creado_por_id'] as num?)?.toInt(),
      creadoEn: DateTime.tryParse(json['creado_en']?.toString() ?? ''),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'fecha': _toDateOnly(date),
      'tipo_movimiento': tipoMovimiento,
      'categoria_huevo': categoria,
      'cantidad': quantity,
      'descripcion': description,
      'origen': origen,
      'creado_por_id': creadoPorId,
      'creado_en': creadoEn?.toIso8601String(),
    };
  }

  Map<String, dynamic> toRequestJson() {
    return {
      'fecha': _toDateOnly(date),
      'tipo_movimiento': tipoMovimiento.trim().toUpperCase(),
      'categoria_huevo': categoria.trim().toUpperCase(),
      'cantidad': quantity,
      'descripcion': description.trim(),
      'origen': origen.trim().toUpperCase(),
    };
  }

  EggMovement copyWith({
    int? id,
    DateTime? date,
    String? tipoMovimiento,
    String? categoria,
    int? quantity,
    String? description,
    String? origen,
    int? creadoPorId,
    DateTime? creadoEn,
  }) {
    return EggMovement(
      id: id ?? this.id,
      date: date ?? this.date,
      tipoMovimiento: tipoMovimiento ?? this.tipoMovimiento,
      categoria: categoria ?? this.categoria,
      quantity: quantity ?? this.quantity,
      description: description ?? this.description,
      origen: origen ?? this.origen,
      creadoPorId: creadoPorId ?? this.creadoPorId,
      creadoEn: creadoEn ?? this.creadoEn,
    );
  }

  static String _toDateOnly(DateTime value) {
    final mes = value.month.toString().padLeft(2, '0');
    final day = value.day.toString().padLeft(2, '0');
    return '${value.year}-$mes-$day';
  }
}


