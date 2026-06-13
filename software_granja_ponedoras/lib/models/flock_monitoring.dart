class FlockMonitoring {
  const FlockMonitoring({
    required this.id,
    required this.loteId,
    required this.loteCodigo,
    this.loteEtapa = 'DEVELOPMENT',
    required this.date,
    required this.avesVivas,
    required this.mortalidadDiaria,
    this.pesoPromedio,
    this.temperature,
    this.humidity,
    required this.estadoSalud,
    this.puntajeRiesgo = 0,
    this.nivelRiesgo = 'NORMAL',
    this.etiquetaRiesgo = 'Riesgo sanitario bajo',
    this.resumenPrediccion = '',
    this.razonesRiesgo = const [],
    this.recomendaciones = const [],
    this.sugerenciasVacunas = const [],
    this.esParcial = false,
    required this.observaciones,
    this.creadoPorId,
    this.creadoEn,
  });

  final int id;
  final int loteId;
  final String loteCodigo;
  final String loteEtapa;
  final DateTime date;
  final int avesVivas;
  final int mortalidadDiaria;
  final double? pesoPromedio;
  final double? temperature;
  final double? humidity;
  final String estadoSalud;
  final int puntajeRiesgo;
  final String nivelRiesgo;
  final String etiquetaRiesgo;
  final String resumenPrediccion;
  final List<String> razonesRiesgo;
  final List<String> recomendaciones;
  final List<String> sugerenciasVacunas;
  final bool esParcial;
  final String observaciones;
  final int? creadoPorId;
  final DateTime? creadoEn;

  factory FlockMonitoring.fromJson(Map<String, dynamic> json) {
    return FlockMonitoring(
      id: (json['id'] as num?)?.toInt() ?? 0,
      loteId: (json['lote_id'] as num?)?.toInt() ?? 0,
      loteCodigo: json['lote_codigo']?.toString() ?? '',
      loteEtapa: json['lote_etapa']?.toString() ?? 'DEVELOPMENT',
      date: DateTime.tryParse(json['fecha']?.toString() ?? '') ?? DateTime.now(),
      avesVivas: (json['aves_vivas'] as num?)?.toInt() ?? 0,
      mortalidadDiaria: (json['mortalidad_diaria'] as num?)?.toInt() ?? 0,
      pesoPromedio: _asDouble(json['peso_promedio']),
      temperature: _asDouble(json['temperatura']),
      humidity: _asDouble(json['humedad']),
      estadoSalud: json['estado_salud']?.toString() ?? 'NORMAL',
      puntajeRiesgo: (json['puntaje_riesgo'] as num?)?.toInt() ?? 0,
      nivelRiesgo: json['nivel_riesgo']?.toString() ?? 'NORMAL',
      etiquetaRiesgo:
          json['etiqueta_riesgo']?.toString() ?? 'Riesgo sanitario bajo',
      resumenPrediccion: json['resumen_prediccion']?.toString() ?? '',
      razonesRiesgo: _asStringList(json['razones_riesgo']),
      recomendaciones: _asStringList(json['recomendaciones']),
      sugerenciasVacunas: _asStringList(json['sugerencias_vacunas']),
      esParcial: json['es_parcial'] as bool? ?? false,
      observaciones: json['observaciones']?.toString() ?? '',
      creadoPorId: (json['creado_por_id'] as num?)?.toInt(),
      creadoEn: DateTime.tryParse(json['creado_en']?.toString() ?? ''),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'lote_id': loteId,
      'lote_codigo': loteCodigo,
      'lote_etapa': loteEtapa,
      'fecha': _toDateOnly(date),
      'aves_vivas': avesVivas,
      'mortalidad_diaria': mortalidadDiaria,
      'peso_promedio': pesoPromedio,
      'temperatura': temperature,
      'humedad': humidity,
      'estado_salud': estadoSalud,
      'puntaje_riesgo': puntajeRiesgo,
      'nivel_riesgo': nivelRiesgo,
      'etiqueta_riesgo': etiquetaRiesgo,
      'resumen_prediccion': resumenPrediccion,
      'razones_riesgo': razonesRiesgo,
      'recomendaciones': recomendaciones,
      'sugerencias_vacunas': sugerenciasVacunas,
      'es_parcial': esParcial,
      'observaciones': observaciones,
      'creado_por_id': creadoPorId,
      'creado_en': creadoEn?.toIso8601String(),
    };
  }

  Map<String, dynamic> toRequestJson() {
    return {
      'lote_id': loteId,
      'fecha': _toDateOnly(date),
      'aves_vivas': avesVivas,
      'mortalidad_diaria': mortalidadDiaria,
      'peso_promedio': pesoPromedio,
      'temperatura': temperature,
      'humedad': humidity,
      'estado_salud': estadoSalud.trim().toUpperCase(),
      'observaciones': observaciones.trim(),
    };
  }

  FlockMonitoring copyWith({
    int? id,
    int? loteId,
    String? loteCodigo,
    String? loteEtapa,
    DateTime? date,
    int? avesVivas,
    int? mortalidadDiaria,
    double? pesoPromedio,
    double? temperature,
    double? humidity,
    String? estadoSalud,
    int? puntajeRiesgo,
    String? nivelRiesgo,
    String? etiquetaRiesgo,
    String? resumenPrediccion,
    List<String>? razonesRiesgo,
    List<String>? recomendaciones,
    List<String>? sugerenciasVacunas,
    bool? esParcial,
    String? observaciones,
    int? creadoPorId,
    DateTime? creadoEn,
  }) {
    return FlockMonitoring(
      id: id ?? this.id,
      loteId: loteId ?? this.loteId,
      loteCodigo: loteCodigo ?? this.loteCodigo,
      loteEtapa: loteEtapa ?? this.loteEtapa,
      date: date ?? this.date,
      avesVivas: avesVivas ?? this.avesVivas,
      mortalidadDiaria: mortalidadDiaria ?? this.mortalidadDiaria,
      pesoPromedio: pesoPromedio ?? this.pesoPromedio,
      temperature: temperature ?? this.temperature,
      humidity: humidity ?? this.humidity,
      estadoSalud: estadoSalud ?? this.estadoSalud,
      puntajeRiesgo: puntajeRiesgo ?? this.puntajeRiesgo,
      nivelRiesgo: nivelRiesgo ?? this.nivelRiesgo,
      etiquetaRiesgo: etiquetaRiesgo ?? this.etiquetaRiesgo,
      resumenPrediccion: resumenPrediccion ?? this.resumenPrediccion,
      razonesRiesgo: razonesRiesgo ?? this.razonesRiesgo,
      recomendaciones: recomendaciones ?? this.recomendaciones,
      sugerenciasVacunas: sugerenciasVacunas ?? this.sugerenciasVacunas,
      esParcial: esParcial ?? this.esParcial,
      observaciones: observaciones ?? this.observaciones,
      creadoPorId: creadoPorId ?? this.creadoPorId,
      creadoEn: creadoEn ?? this.creadoEn,
    );
  }

  static double? _asDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }

  static List<String> _asStringList(dynamic value) {
    if (value is! List) return const [];
    return value.map((item) => item.toString()).toList();
  }

  static String _toDateOnly(DateTime value) {
    final mes = value.month.toString().padLeft(2, '0');
    final day = value.day.toString().padLeft(2, '0');
    return '${value.year}-$mes-$day';
  }
}


