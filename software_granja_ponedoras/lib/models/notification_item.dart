class NotificationItem {
  const NotificationItem({
    required this.id,
    required this.titulo,
    required this.mensaje,
    required this.creadoEn,
    required this.leido,
    required this.tipoNotificacion,
  });

  final int id;
  final String titulo;
  final String mensaje;
  final DateTime creadoEn;
  final bool leido;
  final String tipoNotificacion;
  String get title => titulo;
  String get message => mensaje;
  DateTime get date => creadoEn;
  bool get read => leido;
  String get type => tipoNotificacion;

  factory NotificationItem.fromJson(Map<String, dynamic> json) {
    final rawDate = json['creado_en'] ?? json['fecha'];
    final rawRead = json['leido'];
    final rawType = json['tipo_notificacion'];
    return NotificationItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      titulo: json['titulo']?.toString() ?? '',
      mensaje: json['mensaje']?.toString() ?? '',
      creadoEn: DateTime.tryParse(rawDate?.toString() ?? '') ?? DateTime.now(),
      leido: rawRead is bool ? rawRead : false,
      tipoNotificacion: rawType?.toString() ?? 'SYSTEM',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'titulo': titulo,
      'mensaje': mensaje,
      'creado_en': creadoEn.toIso8601String(),
      'leido': leido,
      'tipo_notificacion': tipoNotificacion,
    };
  }

  NotificationItem copyWith({
    int? id,
    String? titulo,
    String? mensaje,
    DateTime? creadoEn,
    bool? leido,
    String? tipoNotificacion,
  }) {
    return NotificationItem(
      id: id ?? this.id,
      titulo: titulo ?? this.titulo,
      mensaje: mensaje ?? this.mensaje,
      creadoEn: creadoEn ?? this.creadoEn,
      leido: leido ?? this.leido,
      tipoNotificacion: tipoNotificacion ?? this.tipoNotificacion,
    );
  }
}
