class ProductionDetail {
  const ProductionDetail({
    required this.id,
    required this.production,
    required this.categoriaHuevo,
    required this.quantity,
  });

  final int id;
  final int production;
  final String categoriaHuevo;
  final int quantity;

  factory ProductionDetail.fromJson(Map<String, dynamic> json) {
    return ProductionDetail(
      id: (json['id'] as num?)?.toInt() ?? 0,
      production: (json['produccion_id'] as num?)?.toInt() ?? 0,
      categoriaHuevo: json['categoria_huevo']?.toString() ?? '',
      quantity: (json['cantidad'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'produccion_id': production,
      'categoria_huevo': categoriaHuevo,
      'cantidad': quantity,
    };
  }

  Map<String, dynamic> toRequestJson({bool includeProduction = true}) {
    return {
      if (includeProduction && production > 0) 'produccion_id': production,
      'categoria_huevo': categoriaHuevo.trim().toUpperCase(),
      'cantidad': quantity,
    };
  }

  ProductionDetail copyWith({
    int? id,
    int? production,
    String? categoriaHuevo,
    int? quantity,
  }) {
    return ProductionDetail(
      id: id ?? this.id,
      production: production ?? this.production,
      categoriaHuevo: categoriaHuevo ?? this.categoriaHuevo,
      quantity: quantity ?? this.quantity,
    );
  }
}

