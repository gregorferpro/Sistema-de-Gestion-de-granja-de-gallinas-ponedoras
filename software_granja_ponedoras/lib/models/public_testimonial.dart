class PublicTestimonial {
  const PublicTestimonial({
    required this.id,
    required this.nombre,
    required this.comentario,
    required this.creadoEn,
  });

  final int id;
  final String nombre;
  final String comentario;
  final DateTime? creadoEn;

  factory PublicTestimonial.fromJson(Map<String, dynamic> json) {
    return PublicTestimonial(
      id: (json['id'] as num?)?.toInt() ?? 0,
      nombre: json['nombre']?.toString() ?? '',
      comentario: json['comentario']?.toString() ?? '',
      creadoEn: DateTime.tryParse(json['creado_en']?.toString() ?? ''),
    );
  }
}


