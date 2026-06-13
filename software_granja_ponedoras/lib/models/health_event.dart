class HealthEvent {
  const HealthEvent({
    required this.id,
    required this.loteId,
    required this.loteCodigo,
    required this.date,
    required this.eventType,
    required this.description,
    required this.responsible,
    this.creadoPorId,
    this.creadoEn,
  });

  final int id;
  final int loteId;
  final String loteCodigo;
  final DateTime date;
  final String eventType;
  final String description;
  final String responsible;
  final int? creadoPorId;
  final DateTime? creadoEn;

  factory HealthEvent.fromJson(Map<String, dynamic> json) {
    return HealthEvent(
      id: (json['id'] as num?)?.toInt() ?? 0,
      loteId: (json['lote_id'] as num?)?.toInt() ?? 0,
      loteCodigo: json['lote_codigo']?.toString() ?? '',
      date: DateTime.tryParse(json['fecha']?.toString() ?? '') ?? DateTime.now(),
      eventType: json['tipo_evento']?.toString() ?? 'OBSERVATION',
      description: json['descripcion']?.toString() ?? '',
      responsible: json['responsable']?.toString() ?? '',
      creadoPorId: (json['creado_por_id'] as num?)?.toInt(),
      creadoEn: DateTime.tryParse(json['creado_en']?.toString() ?? ''),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'lote_id': loteId,
      'lote_codigo': loteCodigo,
      'fecha': _toDateOnly(date),
      'tipo_evento': eventType,
      'descripcion': description,
      'responsable': responsible,
      'creado_por_id': creadoPorId,
      'creado_en': creadoEn?.toIso8601String(),
    };
  }

  Map<String, dynamic> toRequestJson() {
    return {
      'lote_id': loteId,
      'fecha': _toDateOnly(date),
      'tipo_evento': eventType.trim().toUpperCase(),
      'descripcion': description.trim(),
      'responsable': responsible.trim(),
    };
  }

  HealthEvent copyWith({
    int? id,
    int? loteId,
    String? loteCodigo,
    DateTime? date,
    String? eventType,
    String? description,
    String? responsible,
    int? creadoPorId,
    DateTime? creadoEn,
  }) {
    return HealthEvent(
      id: id ?? this.id,
      loteId: loteId ?? this.loteId,
      loteCodigo: loteCodigo ?? this.loteCodigo,
      date: date ?? this.date,
      eventType: eventType ?? this.eventType,
      description: description ?? this.description,
      responsible: responsible ?? this.responsible,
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


