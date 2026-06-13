class AppUser {
  const AppUser({
    required this.id,
    required this.nombre,
    required this.usuario,
    required this.correo,
    required this.rol,
    this.nombres = '',
    this.apellidos = '',
    this.telefono = '',
    this.activo = true,
    this.estado = 'ACTIVE',
    this.creadoEn,
    this.actualizadoEn,
  });

  final int id;
  final String nombre;
  final String usuario;
  final String correo;
  final String rol;
  final String nombres;
  final String apellidos;
  final String telefono;
  final bool activo;
  final String estado;
  final DateTime? creadoEn;
  final DateTime? actualizadoEn;

  factory AppUser.fromJson(Map<String, dynamic> json) {
    final usuario =
        json['usuario']?.toString() ??
        json['nombre_usuario']?.toString() ??
        '';
    final nombres = json['nombres']?.toString() ?? '';
    final apellidos = json['apellidos']?.toString() ?? '';
    final combinedName = [
      nombres.trim(),
      apellidos.trim(),
    ].where((value) => value.isNotEmpty).join(' ').trim();
    final nombreCompleto =
        json['nombre_completo']?.toString() ??
        json['nombre']?.toString() ??
        (combinedName.isNotEmpty ? combinedName : usuario);
    final activo = _asBool(
      json['activo'],
      defaultValue:
          (json['estado']?.toString().toUpperCase() ?? 'ACTIVE') == 'ACTIVE',
    );

    return AppUser(
      id: (json['id'] as num?)?.toInt() ?? 0,
      nombre: nombreCompleto,
      usuario: usuario,
      correo: json['correo']?.toString() ?? '',
      rol: json['rol']?.toString().toUpperCase() ?? '',
      nombres: nombres,
      apellidos: apellidos,
      telefono: json['telefono']?.toString() ?? '',
      activo: activo,
      estado:
          json['estado']?.toString().toUpperCase() ??
          (activo ? 'ACTIVE' : 'INACTIVE'),
      creadoEn: _asDateTime(json['creado_en']),
      actualizadoEn: _asDateTime(json['actualizado_en']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nombre': nombre,
      'usuario': usuario,
      'correo': correo,
      'rol': rol,
      'nombres': nombres,
      'apellidos': apellidos,
      'telefono': telefono,
      'activo': activo,
      'estado': estado,
      'creado_en': creadoEn?.toIso8601String(),
      'actualizado_en': actualizadoEn?.toIso8601String(),
    };
  }

  Map<String, dynamic> toRequestJson({String? contrasena}) {
    return {
      'usuario': usuario.trim(),
      'correo': correo.trim(),
      'nombres': nombres.trim(),
      'apellidos': apellidos.trim(),
      'rol': rol.trim().toUpperCase(),
      'telefono': telefono.trim(),
      'activo': activo,
      if (contrasena != null && contrasena.trim().isNotEmpty)
        'contrasena': contrasena.trim(),
    };
  }

  AppUser copyWith({
    int? id,
    String? nombre,
    String? usuario,
    String? correo,
    String? rol,
    String? nombres,
    String? apellidos,
    String? telefono,
    bool? activo,
    String? estado,
    DateTime? creadoEn,
    DateTime? actualizadoEn,
  }) {
    return AppUser(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      usuario: usuario ?? this.usuario,
      correo: correo ?? this.correo,
      rol: rol ?? this.rol,
      nombres: nombres ?? this.nombres,
      apellidos: apellidos ?? this.apellidos,
      telefono: telefono ?? this.telefono,
      activo: activo ?? this.activo,
      estado: estado ?? this.estado,
      creadoEn: creadoEn ?? this.creadoEn,
      actualizadoEn: actualizadoEn ?? this.actualizadoEn,
    );
  }

  static DateTime? _asDateTime(dynamic value) {
    final raw = value?.toString();
    if (raw == null || raw.isEmpty) return null;
    return DateTime.tryParse(raw);
  }

  static bool _asBool(dynamic value, {required bool defaultValue}) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    final normalized = value?.toString().trim().toLowerCase();
    if (normalized == 'true' || normalized == '1') return true;
    if (normalized == 'false' || normalized == '0') return false;
    return defaultValue;
  }
}

