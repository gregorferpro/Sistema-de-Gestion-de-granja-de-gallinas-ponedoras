class FlockBatch {
  const FlockBatch({
    required this.id,
    required this.codigo,
    required this.fechaInicio,
    this.fechaFin,
    required this.cantidadInicial,
    required this.cantidadActual,
    this.mortalidad = 0,
    required this.stage,
    required this.estado,
    this.creadoEn,
    this.actualizadoEn,
  });

  final int id;
  final String codigo;
  final DateTime fechaInicio;
  final DateTime? fechaFin;
  final int cantidadInicial;
  final int cantidadActual;
  final int mortalidad;
  final String stage;
  final String estado;
  final DateTime? creadoEn;
  final DateTime? actualizadoEn;

  factory FlockBatch.fromJson(Map<String, dynamic> json) {
    final initial = (json['cantidad_inicial'] as num?)?.toInt() ?? 0;
    final current = (json['cantidad_actual'] as num?)?.toInt() ?? initial;
    final mortality =
        (json['mortality_count'] as num?)?.toInt() ?? (initial - current);

    return FlockBatch(
      id: (json['id'] as num?)?.toInt() ?? 0,
      codigo: json['codigo']?.toString() ?? '',
      fechaInicio: _asDate(json['fecha_inicio']) ?? DateTime.now(),
      fechaFin: _asDate(json['fecha_fin']),
      cantidadInicial: initial,
      cantidadActual: current,
      mortalidad: mortality < 0 ? 0 : mortality,
      stage: json['etapa']?.toString() ?? 'DEVELOPMENT',
      estado: json['estado']?.toString() ?? 'ACTIVE',
      creadoEn: _asDateTime(json['creado_en']),
      actualizadoEn: _asDateTime(json['actualizado_en']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'codigo': codigo,
      'fecha_inicio': _toDateOnly(fechaInicio),
      'fecha_fin': fechaFin == null ? null : _toDateOnly(fechaFin!),
      'cantidad_inicial': cantidadInicial,
      'cantidad_actual': cantidadActual,
      'mortality_count': mortalidad,
      'etapa': stage,
      'estado': estado,
      'creado_en': creadoEn?.toIso8601String(),
      'actualizado_en': actualizadoEn?.toIso8601String(),
    };
  }

  Map<String, dynamic> toRequestJson() {
    return {
      'codigo': codigo.trim(),
      'fecha_inicio': _toDateOnly(fechaInicio),
      'cantidad_inicial': cantidadInicial,
      'cantidad_actual': cantidadActual,
      'etapa': stage,
      'estado': estado,
      if (fechaFin != null) 'fecha_fin': _toDateOnly(fechaFin!),
    };
  }

  FlockBatch copyWith({
    int? id,
    String? codigo,
    DateTime? fechaInicio,
    DateTime? fechaFin,
    int? cantidadInicial,
    int? cantidadActual,
    int? mortalidad,
    String? stage,
    String? estado,
    DateTime? creadoEn,
    DateTime? actualizadoEn,
  }) {
    return FlockBatch(
      id: id ?? this.id,
      codigo: codigo ?? this.codigo,
      fechaInicio: fechaInicio ?? this.fechaInicio,
      fechaFin: fechaFin ?? this.fechaFin,
      cantidadInicial: cantidadInicial ?? this.cantidadInicial,
      cantidadActual: cantidadActual ?? this.cantidadActual,
      mortalidad: mortalidad ?? this.mortalidad,
      stage: stage ?? this.stage,
      estado: estado ?? this.estado,
      creadoEn: creadoEn ?? this.creadoEn,
      actualizadoEn: actualizadoEn ?? this.actualizadoEn,
    );
  }

  static DateTime? _asDate(dynamic value) {
    final raw = value?.toString();
    if (raw == null || raw.isEmpty) return null;
    return DateTime.tryParse(raw);
  }

  static DateTime? _asDateTime(dynamic value) {
    final raw = value?.toString();
    if (raw == null || raw.isEmpty) return null;
    return DateTime.tryParse(raw);
  }

  static String _toDateOnly(DateTime value) {
    final mes = value.month.toString().padLeft(2, '0');
    final day = value.day.toString().padLeft(2, '0');
    return '${value.year}-$mes-$day';
  }
}


