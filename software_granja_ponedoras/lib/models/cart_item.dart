class CartItem {
  const CartItem({
    required this.categoria,
    required this.categoriaHuevoLabel,
    required this.tipoUnidad,
    int? cantidad,
    int? quantity,
    required this.precioUnitario,
    required this.availableStockEggs,
    required this.maxQuantity,
    required this.precioPublico,
    required this.precioPorMaple,
    required this.precioPorPaquete,
    String? descripcion,
    String? description,
  }) : cantidad = cantidad ?? quantity ?? 0,
       descripcion = descripcion ?? description ?? '';

  final String categoria;
  final String categoriaHuevoLabel;
  final String tipoUnidad;
  final int cantidad;
  final double precioUnitario;
  final int availableStockEggs;
  final int maxQuantity;
  final double precioPublico;
  final double precioPorMaple;
  final double precioPorPaquete;
  final String descripcion;
  int get quantity => cantidad;
  String get description => descripcion;

  int get eggsPerUnit => tipoUnidad == 'PACKAGE' ? 300 : 30;
  int get eggsEquivalent => cantidad * eggsPerUnit;
  double get subtotal => cantidad * precioUnitario;

  CartItem copyWith({
    String? categoria,
    String? categoriaHuevoLabel,
    String? tipoUnidad,
    int? cantidad,
    int? quantity,
    double? precioUnitario,
    int? availableStockEggs,
    int? maxQuantity,
    double? precioPublico,
    double? precioPorMaple,
    double? precioPorPaquete,
    String? descripcion,
    String? description,
  }) {
    return CartItem(
      categoria: categoria ?? this.categoria,
      categoriaHuevoLabel: categoriaHuevoLabel ?? this.categoriaHuevoLabel,
      tipoUnidad: tipoUnidad ?? this.tipoUnidad,
      cantidad: cantidad ?? quantity ?? this.cantidad,
      precioUnitario: precioUnitario ?? this.precioUnitario,
      availableStockEggs: availableStockEggs ?? this.availableStockEggs,
      maxQuantity: maxQuantity ?? this.maxQuantity,
      precioPublico: precioPublico ?? this.precioPublico,
      precioPorMaple: precioPorMaple ?? this.precioPorMaple,
      precioPorPaquete: precioPorPaquete ?? this.precioPorPaquete,
      descripcion: descripcion ?? description ?? this.descripcion,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'categoria': categoria,
      'category_label': categoriaHuevoLabel,
      'tipo_unidad': tipoUnidad,
      'cantidad': cantidad,
      'precio_unitario': precioUnitario,
      'available_stock_eggs': availableStockEggs,
      'max_quantity': maxQuantity,
      'precio_publico': precioPublico,
      'precio_por_maple': precioPorMaple,
      'precio_por_paquete': precioPorPaquete,
      'descripcion': descripcion,
    };
  }

  factory CartItem.fromJson(Map<String, dynamic> json) {
    final tipoUnidad = _normalizedUnitType(json['tipo_unidad']);
    final precioPorMaple = _asDouble(json['precio_por_maple']);
    return CartItem(
      categoria: json['categoria']?.toString().trim().toUpperCase() ?? '',
      categoriaHuevoLabel: json['category_label']?.toString() ?? '',
      tipoUnidad: tipoUnidad,
      cantidad: (json['cantidad'] as num?)?.toInt() ?? 0,
      precioUnitario: _asDouble(json['precio_unitario']),
      availableStockEggs: (json['available_stock_eggs'] as num?)?.toInt() ?? 0,
      maxQuantity: (json['max_quantity'] as num?)?.toInt() ?? 0,
      precioPublico: _asDouble(json['precio_publico'], fallback: precioPorMaple),
      precioPorMaple: precioPorMaple,
      precioPorPaquete: _asDouble(json['precio_por_paquete']),
      descripcion: json['descripcion']?.toString() ?? '',
    );
  }

  static String _normalizedUnitType(dynamic raw) {
    final normalized = raw?.toString().trim().toUpperCase();
    if (normalized == 'PACKAGE' || normalized == 'PAQUETE') {
      return 'PACKAGE';
    }
    return 'MAPLE';
  }

  static double _asDouble(dynamic value, {double fallback = 0}) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? fallback;
  }
}

