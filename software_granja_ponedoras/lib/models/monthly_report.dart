class MonthlyReport {
  const MonthlyReport({
    required this.mes,
    required this.anio,
    required this.totalIngresos,
    required this.totalEgresos,
    required this.gananciaPerdida,
  });

  final int mes;
  final int anio;
  final double totalIngresos;
  final double totalEgresos;
  final double gananciaPerdida;

  factory MonthlyReport.fromJson(Map<String, dynamic> json) {
    return MonthlyReport(
      mes: (json['mes'] as num?)?.toInt() ?? 0,
      anio: (json['anio'] as num?)?.toInt() ?? 0,
      totalIngresos: _toDouble(json['total_ingresos']) ?? 0,
      totalEgresos: _toDouble(json['total_egresos']) ?? 0,
      gananciaPerdida: _toDouble(json['ganancia_perdida']) ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'mes': mes,
      'anio': anio,
      'total_ingresos': totalIngresos,
      'total_egresos': totalEgresos,
      'ganancia_perdida': gananciaPerdida,
    };
  }

  static double? _toDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }
}


