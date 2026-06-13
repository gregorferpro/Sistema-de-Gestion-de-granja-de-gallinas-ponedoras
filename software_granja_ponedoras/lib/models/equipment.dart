class Equipment {
  const Equipment({
    required this.id,
    required this.nombre,
    required this.tipoEquipo,
    required this.quantity,
    required this.estado,
    this.fechaCompra,
    required this.observation,
    this.creadoEn,
    this.actualizadoEn,
  });

  final int id;
  final String nombre;
  final String tipoEquipo;
  final int quantity;
  final String estado;
  final DateTime? fechaCompra;
  final String observation;
  final DateTime? creadoEn;
  final DateTime? actualizadoEn;

  factory Equipment.fromJson(Map<String, dynamic> json) {
    return Equipment(
      id: (json['id'] as num?)?.toInt() ?? 0,
      nombre: json['nombre']?.toString() ?? '',
      tipoEquipo: json['tipo_equipo']?.toString() ?? '',
      quantity: (json['cantidad'] as num?)?.toInt() ?? 0,
      estado: json['estado']?.toString() ?? 'AVAILABLE',
      fechaCompra: DateTime.tryParse(json['fecha_compra']?.toString() ?? ''),
      observation: json['observacion']?.toString() ?? '',
      creadoEn: DateTime.tryParse(json['creado_en']?.toString() ?? ''),
      actualizadoEn: DateTime.tryParse(json['actualizado_en']?.toString() ?? ''),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nombre': nombre,
      'tipo_equipo': tipoEquipo,
      'cantidad': quantity,
      'estado': estado,
      'fecha_compra': fechaCompra == null ? null : _toDateOnly(fechaCompra!),
      'observacion': observation,
      'creado_en': creadoEn?.toIso8601String(),
      'actualizado_en': actualizadoEn?.toIso8601String(),
    };
  }

  Map<String, dynamic> toRequestJson() {
    return {
      'nombre': nombre.trim(),
      'tipo_equipo': tipoEquipo.trim(),
      'cantidad': quantity,
      'estado': estado.trim().toUpperCase(),
      'fecha_compra': fechaCompra == null ? null : _toDateOnly(fechaCompra!),
      'observacion': observation.trim(),
    };
  }

  Equipment copyWith({
    int? id,
    String? nombre,
    String? tipoEquipo,
    int? quantity,
    String? estado,
    DateTime? fechaCompra,
    String? observation,
    DateTime? creadoEn,
    DateTime? actualizadoEn,
  }) {
    return Equipment(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      tipoEquipo: tipoEquipo ?? this.tipoEquipo,
      quantity: quantity ?? this.quantity,
      estado: estado ?? this.estado,
      fechaCompra: fechaCompra ?? this.fechaCompra,
      observation: observation ?? this.observation,
      creadoEn: creadoEn ?? this.creadoEn,
      actualizadoEn: actualizadoEn ?? this.actualizadoEn,
    );
  }

  static String _toDateOnly(DateTime value) {
    final mes = value.month.toString().padLeft(2, '0');
    final day = value.day.toString().padLeft(2, '0');
    return '${value.year}-$mes-$day';
  }
}


