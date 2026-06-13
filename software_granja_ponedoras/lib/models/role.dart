class Role {
  const Role({required this.id, required this.nombre, required this.description});

  final int id;
  final String nombre;
  final String description;

  factory Role.fromJson(Map<String, dynamic> json) {
    return Role(
      id: json['id'] as int,
      nombre: json['nombre'] as String,
      description: json['descripcion'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {'id': id, 'nombre': nombre, 'descripcion': description};
  }

  Role copyWith({int? id, String? nombre, String? description}) {
    return Role(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      description: description ?? this.description,
    );
  }
}

