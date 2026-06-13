class DeliveryLocation {
  const DeliveryLocation({
    required this.id,
    required this.direccion,
    String? referencia,
    String? reference,
    this.clienteId,
    double? latitud,
    double? longitud,
    double? latitude,
    double? longitude,
    this.creadoEn,
  }) : referencia = referencia ?? reference ?? '',
       latitud = latitud ?? latitude,
       longitud = longitud ?? longitude;

  final int id;
  final int? clienteId;
  final String direccion;
  final String referencia;
  final double? latitud;
  final double? longitud;
  double? get latitude => latitud;
  double? get longitude => longitud;
  String get reference => referencia;
  final DateTime? creadoEn;

  factory DeliveryLocation.fromJson(Map<String, dynamic> json) {
    return DeliveryLocation(
      id: (json['id'] as num?)?.toInt() ?? 0,
      clienteId:
          (json['cliente_id'] as num?)?.toInt() ??
          (json['cliente'] as num?)?.toInt(),
      direccion: json['direccion']?.toString() ?? '',
      referencia: json['referencia']?.toString() ?? '',
      latitud: _toDouble(json['latitud']),
      longitud: _toDouble(json['longitud']),
      creadoEn: _toDateTime(json['creado_en']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      if (clienteId != null) 'cliente_id': clienteId,
      'direccion': direccion,
      'referencia': referencia,
      'latitud': latitud,
      'longitud': longitud,
      'creado_en': creadoEn?.toIso8601String(),
    };
  }

  Map<String, dynamic> toRequestJson() {
    return {
      'direccion': direccion,
      'referencia': referencia,
      'latitud': latitud,
      'longitud': longitud,
    };
  }

  DeliveryLocation copyWith({
    int? id,
    int? clienteId,
    String? direccion,
    String? referencia,
    double? latitud,
    double? longitud,
    DateTime? creadoEn,
  }) {
    return DeliveryLocation(
      id: id ?? this.id,
      clienteId: clienteId ?? this.clienteId,
      direccion: direccion ?? this.direccion,
      referencia: referencia ?? this.referencia,
      latitud: latitud ?? this.latitud,
      longitud: longitud ?? this.longitud,
      creadoEn: creadoEn ?? this.creadoEn,
    );
  }

  static double? _toDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }

  static DateTime? _toDateTime(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString());
  }
}

