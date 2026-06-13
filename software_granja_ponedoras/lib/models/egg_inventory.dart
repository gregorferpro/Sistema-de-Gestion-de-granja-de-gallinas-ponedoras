class EggInventory {
  static const int eggsPerMaple = 30;
  static const int eggsPerPackage = 300;
  static const int maxMaplesPerOrder = 100;
  static const int maxPackagesPerOrder = 10;

  const EggInventory({
    required this.id,
    required this.categoria,
    required this.stockActual,
    required this.stockMinimo,
    required this.precioPublico,
    required this.precioPorMaple,
    required this.precioPorPaquete,
    required this.availableMaples,
    required this.availablePackages,
    required this.maxMaplesAllowed,
    required this.maxPackagesAllowed,
    required this.activo,
    required this.disponible,
    required this.categoriaHuevoLabel,
    required this.estadoLabel,
    this.descripcion = '',
    this.stockBajo = false,
    this.actualizadoEn,
    this.creadoEn,
  });

  final int id;
  final String categoria;
  final int stockActual;
  final int stockMinimo;
  final double precioPublico;
  final double precioPorMaple;
  final double precioPorPaquete;
  final int availableMaples;
  final int availablePackages;
  final int maxMaplesAllowed;
  final int maxPackagesAllowed;
  final bool activo;
  final bool disponible;
  final String categoriaHuevoLabel;
  final String estadoLabel;
  final String descripcion;
  String get description => descripcion;
  final bool stockBajo;
  final DateTime? creadoEn;
  final DateTime? actualizadoEn;

  factory EggInventory.fromJson(Map<String, dynamic> json) {
    final categoria = json['categoria_huevo']?.toString() ?? '';
    final normalizedCategory = categoria.trim().toUpperCase();
    final resolvedCurrentStock =
        (json['stock_actual'] as num?)?.toInt() ?? 0;
    final resolvedAvailableMaples =
        (json['maples_disponibles'] as num?)?.toInt() ??
        (resolvedCurrentStock ~/ eggsPerMaple);
    final resolvedAvailablePackages =
        (json['paquetes_disponibles'] as num?)?.toInt() ??
        (resolvedCurrentStock ~/ eggsPerPackage);
    final resolvedPricePerMaple = _asDouble(
      json['precio_por_maple'],
      fallback: _asDouble(json['precio_publico'], fallback: 0),
    );
    final resolvedPricePerPackage = _asDouble(
      json['precio_por_paquete'],
      fallback: resolvedPricePerMaple * 10,
    );
    final resolvedIsActive = _asBool(json['activo'], fallback: true);
    final resolvedIsAvailable =
        _asBool(json['disponible'], fallback: true) &&
        resolvedIsActive &&
        resolvedCurrentStock >= eggsPerMaple &&
        resolvedPricePerMaple > 0;
    final resolvedStatusLabel = _resolveStatusLabel(
      stockActual: resolvedCurrentStock,
      activo: resolvedIsActive,
      precioPorMaple: resolvedPricePerMaple,
      availableMaples: resolvedAvailableMaples,
      incomingStatusLabel:
          json['estado_label']?.toString(),
    );

    return EggInventory(
      id: (json['id'] as num?)?.toInt() ?? 0,
      categoria: normalizedCategory,
      stockActual: resolvedCurrentStock,
      stockMinimo:
          (json['stock_minimo'] as num?)?.toInt() ?? 0,
      precioPublico: _asDouble(
        json['precio_publico'],
        fallback: resolvedPricePerMaple,
      ),
      precioPorMaple: resolvedPricePerMaple,
      precioPorPaquete: resolvedPricePerPackage,
      availableMaples: resolvedAvailableMaples,
      availablePackages: resolvedAvailablePackages,
      maxMaplesAllowed:
          (json['maximo_maples'] as num?)?.toInt() ??
          (resolvedAvailableMaples > maxMaplesPerOrder
              ? maxMaplesPerOrder
              : resolvedAvailableMaples),
      maxPackagesAllowed:
          (json['maximo_paquetes'] as num?)?.toInt() ??
          (resolvedAvailablePackages > maxPackagesPerOrder
              ? maxPackagesPerOrder
              : resolvedAvailablePackages),
      activo: resolvedIsActive,
      disponible: resolvedIsAvailable,
      categoriaHuevoLabel:
          json['categoria_label']?.toString() ??
          _categoryLabelFor(normalizedCategory),
      estadoLabel: resolvedStatusLabel,
      descripcion: json['descripcion']?.toString() ?? '',
      stockBajo: _asBool(json['stock_bajo']),
      creadoEn: DateTime.tryParse(
        json['creado_en']?.toString() ?? '',
      ),
      actualizadoEn: DateTime.tryParse(
        json['actualizado_en']?.toString() ?? '',
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'categoria_huevo': categoria,
      'stock_actual': stockActual,
      'stock_minimo': stockMinimo,
      'precio_publico': precioPublico,
      'precio_por_maple': precioPorMaple,
      'precio_por_paquete': precioPorPaquete,
      'maples_disponibles': availableMaples,
      'paquetes_disponibles': availablePackages,
      'maximo_maples': maxMaplesAllowed,
      'maximo_paquetes': maxPackagesAllowed,
      'activo': activo,
      'disponible': disponible,
      'categoria_label': categoriaHuevoLabel,
      'estado_label': estadoLabel,
      'descripcion': descripcion,
      'stock_bajo': stockBajo,
      'creado_en': creadoEn?.toIso8601String(),
      'actualizado_en': actualizadoEn?.toIso8601String(),
    };
  }

  EggInventory copyWith({
    int? id,
    String? categoria,
    int? stockActual,
    int? stockMinimo,
    double? precioPublico,
    double? precioPorMaple,
    double? precioPorPaquete,
    int? availableMaples,
    int? availablePackages,
    int? maxMaplesAllowed,
    int? maxPackagesAllowed,
    bool? activo,
    bool? disponible,
    String? categoriaHuevoLabel,
    String? estadoLabel,
    String? descripcion,
    bool? stockBajo,
    DateTime? creadoEn,
    DateTime? actualizadoEn,
  }) {
    return EggInventory(
      id: id ?? this.id,
      categoria: categoria ?? this.categoria,
      stockActual: stockActual ?? this.stockActual,
      stockMinimo: stockMinimo ?? this.stockMinimo,
      precioPublico: precioPublico ?? this.precioPublico,
      precioPorMaple: precioPorMaple ?? this.precioPorMaple,
      precioPorPaquete: precioPorPaquete ?? this.precioPorPaquete,
      availableMaples: availableMaples ?? this.availableMaples,
      availablePackages: availablePackages ?? this.availablePackages,
      maxMaplesAllowed: maxMaplesAllowed ?? this.maxMaplesAllowed,
      maxPackagesAllowed: maxPackagesAllowed ?? this.maxPackagesAllowed,
      activo: activo ?? this.activo,
      disponible: disponible ?? this.disponible,
      categoriaHuevoLabel: categoriaHuevoLabel ?? this.categoriaHuevoLabel,
      estadoLabel: estadoLabel ?? this.estadoLabel,
      descripcion: descripcion ?? this.descripcion,
      stockBajo: stockBajo ?? this.stockBajo,
      creadoEn: creadoEn ?? this.creadoEn,
      actualizadoEn: actualizadoEn ?? this.actualizadoEn,
    );
  }

  static bool _asBool(dynamic value, {bool fallback = false}) {
    if (value == null) return fallback;
    if (value is bool) return value;
    if (value is num) return value != 0;
    final normalized = value?.toString().trim().toLowerCase();
    return normalized == 'true' || normalized == '1';
  }

  static double _asDouble(dynamic value, {double fallback = 0}) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? fallback;
  }

  static String _categoryLabelFor(String categoria) {
    return switch (categoria) {
      'FIRST' => 'Primera',
      'SECOND' => 'Segunda',
      'THIRD' => 'Tercera',
      'FOURTH' => 'Cuarta',
      'FIFTH' => 'Quinta',
      'CRACKED' => 'Picado',
      'STAINED' => 'Manchado',
      'EXTRA' => 'Extra',
      _ => categoria,
    };
  }

  static String _resolveStatusLabel({
    required int stockActual,
    required bool activo,
    required double precioPorMaple,
    required int availableMaples,
    String? incomingStatusLabel,
  }) {
    if (!activo) return 'Inactivo';
    if (stockActual < eggsPerMaple) return 'Sin stock para venta';
    if (precioPorMaple <= 0) return 'Precio no configurado';
    if (availableMaples <= 2) return 'Poco stock';
    if ((incomingStatusLabel ?? '').trim().isNotEmpty) {
      return incomingStatusLabel!.trim();
    }
    return 'Disponible';
  }
}

