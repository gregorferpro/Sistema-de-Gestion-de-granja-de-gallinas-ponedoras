import 'production_detail.dart';

class DailyProduction {
  const DailyProduction({
    required this.id,
    required this.loteId,
    required this.loteCodigo,
    required this.date,
    required this.stockAnterior,
    required this.stockActual,
    required this.totalQuantity,
    required this.observation,
    this.creadoPorId,
    this.creadoEn,
    this.detalles = const [],
  });

  final int id;
  final int loteId;
  final String loteCodigo;
  final DateTime date;
  final int stockAnterior;
  final int stockActual;
  final int totalQuantity;
  final String observation;
  final int? creadoPorId;
  final DateTime? creadoEn;
  final List<ProductionDetail> detalles;

  factory DailyProduction.fromJson(Map<String, dynamic> json) {
    final detailsJson = json['detalles'];
    final detailsList = detailsJson is List
        ? detailsJson
            .map(
              (item) => ProductionDetail.fromJson(
                Map<String, dynamic>.from(item as Map),
              ),
            )
            .toList()
        : const <ProductionDetail>[];

    return DailyProduction(
      id: (json['id'] as num?)?.toInt() ?? 0,
      loteId: (json['lote_id'] as num?)?.toInt() ?? 0,
      loteCodigo: json['lote_codigo']?.toString() ?? '',
      date: DateTime.tryParse(json['fecha']?.toString() ?? '') ?? DateTime.now(),
      stockAnterior: (json['stock_anterior'] as num?)?.toInt() ?? 0,
      stockActual: (json['stock_actual'] as num?)?.toInt() ?? 0,
      totalQuantity: (json['total_cantidad'] as num?)?.toInt() ?? 0,
      observation: json['observacion']?.toString() ?? '',
      creadoPorId: (json['creado_por_id'] as num?)?.toInt(),
      creadoEn: DateTime.tryParse(json['creado_en']?.toString() ?? ''),
      detalles: detailsList,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'lote_id': loteId,
      'lote_codigo': loteCodigo,
      'fecha': _toDateOnly(date),
      'stock_anterior': stockAnterior,
      'stock_actual': stockActual,
      'total_cantidad': totalQuantity,
      'observacion': observation,
      'creado_por_id': creadoPorId,
      'creado_en': creadoEn?.toIso8601String(),
      'detalles': detalles.map((item) => item.toJson()).toList(),
    };
  }

  Map<String, dynamic> toRequestJson({List<ProductionDetail>? detailsPayload}) {
    final payloadDetails = detailsPayload ?? detalles;
    return {
      'lote_id': loteId,
      'fecha': _toDateOnly(date),
      'observacion': observation,
      if (payloadDetails.isNotEmpty)
        'detalles': payloadDetails
            .map((item) => item.toRequestJson(includeProduction: false))
            .toList(),
    };
  }

  DailyProduction copyWith({
    int? id,
    int? loteId,
    String? loteCodigo,
    DateTime? date,
    int? stockAnterior,
    int? stockActual,
    int? totalQuantity,
    String? observation,
    int? creadoPorId,
    DateTime? creadoEn,
    List<ProductionDetail>? detalles,
  }) {
    return DailyProduction(
      id: id ?? this.id,
      loteId: loteId ?? this.loteId,
      loteCodigo: loteCodigo ?? this.loteCodigo,
      date: date ?? this.date,
      stockAnterior: stockAnterior ?? this.stockAnterior,
      stockActual: stockActual ?? this.stockActual,
      totalQuantity: totalQuantity ?? this.totalQuantity,
      observation: observation ?? this.observation,
      creadoPorId: creadoPorId ?? this.creadoPorId,
      creadoEn: creadoEn ?? this.creadoEn,
      detalles: detalles ?? this.detalles,
    );
  }

  static String _toDateOnly(DateTime value) {
    final mes = value.month.toString().padLeft(2, '0');
    final day = value.day.toString().padLeft(2, '0');
    return '${value.year}-$mes-$day';
  }
}


