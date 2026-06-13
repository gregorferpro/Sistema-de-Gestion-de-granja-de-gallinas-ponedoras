class Expense {
  Expense({
    required this.id,
    DateTime? fecha,
    DateTime? date,
    String? tipoEgreso,
    String? etapa,
    String? stage,
    double? monto,
    double? amount,
    this.loteId,
    this.loteCodigo = '',
    String? descripcion,
    String? description,
    this.creadoPorId,
    this.createdById,
    this.creadoEn,
    this.actualizadoEn,
  }) : fecha = fecha ?? date ?? DateTime.now(),
       tipoEgreso = tipoEgreso ?? 'OTHER',
       etapa = etapa ?? stage ?? 'GENERAL',
       monto = monto ?? amount ?? 0,
       descripcion = descripcion ?? description ?? '';

  final int id;
  final DateTime fecha;
  final String tipoEgreso;
  final String etapa;
  final double monto;
  final int? loteId;
  final String loteCodigo;
  final String descripcion;
  final int? creadoPorId;
  final int? createdById;
  final DateTime? creadoEn;
  final DateTime? actualizadoEn;
  DateTime get date => fecha;
  String get stage => etapa;
  double get amount => monto;
  String get description => descripcion;

  factory Expense.fromJson(Map<String, dynamic> json) {
    return Expense(
      id: (json['id'] as num?)?.toInt() ?? 0,
      fecha: _toDate(json['fecha']) ?? DateTime.now(),
      tipoEgreso: json['tipo_egreso']?.toString() ?? 'OTHER',
      etapa: json['etapa']?.toString() ?? 'GENERAL',
      monto: _toDouble(json['monto']) ?? 0,
      loteId: (json['lote_id'] as num?)?.toInt(),
      loteCodigo: json['lote_codigo']?.toString() ?? '',
      descripcion: json['descripcion']?.toString() ?? '',
      creadoPorId:
          (json['creado_por_id'] as num?)?.toInt() ??
          (json['creado_por'] as num?)?.toInt(),
      createdById:
          (json['creado_por_id'] as num?)?.toInt() ??
          (json['creado_por'] as num?)?.toInt(),
      creadoEn: _toDateTime(json['creado_en']),
      actualizadoEn: _toDateTime(json['actualizado_en']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'fecha': _toDateOnly(fecha),
      'tipo_egreso': tipoEgreso,
      'etapa': etapa,
      'monto': monto,
      'lote_id': loteId,
      'lote_codigo': loteCodigo,
      'descripcion': descripcion,
      'creado_por_id': creadoPorId,
      'creado_en': creadoEn?.toIso8601String(),
      'actualizado_en': actualizadoEn?.toIso8601String(),
    };
  }

  Map<String, dynamic> toRequestJson() {
    return {
      'fecha': _toDateOnly(fecha),
      'tipo_egreso': tipoEgreso.trim().toUpperCase(),
      'etapa': etapa.trim().toUpperCase(),
      'monto': monto,
      'lote_id': loteId,
      'descripcion': descripcion.trim(),
    };
  }

  Expense copyWith({
    int? id,
    DateTime? fecha,
    DateTime? date,
    String? tipoEgreso,
    String? etapa,
    String? stage,
    double? monto,
    double? amount,
    int? loteId,
    String? loteCodigo,
    String? descripcion,
    String? description,
    int? creadoPorId,
    int? createdById,
    DateTime? creadoEn,
    DateTime? actualizadoEn,
  }) {
    return Expense(
      id: id ?? this.id,
      fecha: fecha ?? date ?? this.fecha,
      tipoEgreso: tipoEgreso ?? this.tipoEgreso,
      etapa: etapa ?? stage ?? this.etapa,
      monto: monto ?? amount ?? this.monto,
      loteId: loteId ?? this.loteId,
      loteCodigo: loteCodigo ?? this.loteCodigo,
      descripcion: descripcion ?? description ?? this.descripcion,
      creadoPorId: creadoPorId ?? createdById ?? this.creadoPorId,
      createdById: createdById ?? creadoPorId ?? this.createdById,
      creadoEn: creadoEn ?? this.creadoEn,
      actualizadoEn: actualizadoEn ?? this.actualizadoEn,
    );
  }

  static DateTime? _toDate(dynamic value) {
    final raw = value?.toString();
    if (raw == null || raw.trim().isEmpty) return null;
    return DateTime.tryParse(raw);
  }

  static DateTime? _toDateTime(dynamic value) {
    final raw = value?.toString();
    if (raw == null || raw.trim().isEmpty) return null;
    return DateTime.tryParse(raw);
  }

  static double? _toDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }

  static String _toDateOnly(DateTime value) {
    final mes = value.month.toString().padLeft(2, '0');
    final day = value.day.toString().padLeft(2, '0');
    return '${value.year}-$mes-$day';
  }
}


