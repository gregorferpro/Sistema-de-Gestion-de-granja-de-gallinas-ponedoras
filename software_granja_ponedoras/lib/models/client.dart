class Client {
  const Client({
    required this.id,
    required this.nombre,
    required this.telefono,
    required this.correo,
    required this.direccion,
    required this.tipoCliente,
  });

  final int id;
  final String nombre;
  final String telefono;
  final String correo;
  final String direccion;
  final String tipoCliente;

  factory Client.fromJson(Map<String, dynamic> json) {
    return Client(
      id: (json['id'] as num?)?.toInt() ?? 0,
      nombre: json['nombre']?.toString() ?? '',
      telefono: json['telefono']?.toString() ?? '',
      correo: json['correo']?.toString() ?? '',
      direccion: json['direccion']?.toString() ?? '',
      tipoCliente: json['tipo_cliente']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nombre': nombre,
      'telefono': telefono,
      'correo': correo,
      'direccion': direccion,
      'tipo_cliente': tipoCliente,
    };
  }

  Map<String, dynamic> toRequestJson() {
    return {
      'nombre': nombre,
      'telefono': telefono,
      'correo': correo,
      'direccion': direccion,
      'tipo_cliente': tipoCliente,
    };
  }

  Client copyWith({
    int? id,
    String? nombre,
    String? telefono,
    String? correo,
    String? direccion,
    String? tipoCliente,
  }) {
    return Client(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      telefono: telefono ?? this.telefono,
      correo: correo ?? this.correo,
      direccion: direccion ?? this.direccion,
      tipoCliente: tipoCliente ?? this.tipoCliente,
    );
  }
}

