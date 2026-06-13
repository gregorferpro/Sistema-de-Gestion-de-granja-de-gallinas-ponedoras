class FlockRiskPrediction {
  const FlockRiskPrediction({
    required this.loteId,
    required this.loteCodigo,
    this.monitoringId,
    this.monitoringDate,
    required this.puntajeRiesgo,
    required this.nivelRiesgo,
    required this.etiquetaRiesgo,
    required this.razonesRiesgo,
    required this.recomendaciones,
    required this.sugerenciasVacunas,
    required this.resumenPrediccion,
    required this.esParcial,
  });

  final int loteId;
  final String loteCodigo;
  final int? monitoringId;
  final DateTime? monitoringDate;
  final int puntajeRiesgo;
  final String nivelRiesgo;
  final String etiquetaRiesgo;
  final List<String> razonesRiesgo;
  final List<String> recomendaciones;
  final List<String> sugerenciasVacunas;
  final String resumenPrediccion;
  final bool esParcial;

  factory FlockRiskPrediction.fromJson(Map<String, dynamic> json) {
    return FlockRiskPrediction(
      loteId: (json['lote_id'] as num?)?.toInt() ?? 0,
      loteCodigo: json['lote_codigo']?.toString() ?? '',
      monitoringId: (json['monitoreo_id'] as num?)?.toInt(),
      monitoringDate: DateTime.tryParse(
        json['monitoreo_fecha']?.toString() ?? '',
      ),
      puntajeRiesgo: (json['puntaje_riesgo'] as num?)?.toInt() ?? 0,
      nivelRiesgo: json['nivel_riesgo']?.toString() ?? 'NORMAL',
      etiquetaRiesgo:
          json['etiqueta_riesgo']?.toString() ?? 'Riesgo sanitario bajo',
      razonesRiesgo: _asStringList(json['razones_riesgo']),
      recomendaciones: _asStringList(json['recomendaciones']),
      sugerenciasVacunas: _asStringList(json['sugerencias_vacunas']),
      resumenPrediccion: json['resumen_prediccion']?.toString() ?? '',
      esParcial: json['es_parcial'] as bool? ?? false,
    );
  }

  static List<String> _asStringList(dynamic value) {
    if (value is! List) return const [];
    return value.map((item) => item.toString()).toList();
  }
}

