class Validators {
  static String? required(String? value, {String fieldName = 'Este campo'}) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName es obligatorio';
    }
    return null;
  }

  static String? positiveNumber(
    String? value, {
    String fieldName = 'Cantidad',
  }) {
    final requiredError = required(value, fieldName: fieldName);
    if (requiredError != null) return requiredError;

    final number = num.tryParse(value!.replaceAll(',', '.'));
    if (number == null || number <= 0) {
      return '$fieldName debe ser mayor a cero';
    }
    return null;
  }

  static String? telefono(String? value) {
    return required(value, fieldName: 'Teléfono');
  }

  static String? correo(String? value) {
    final requiredError = required(value, fieldName: 'Correo');
    if (requiredError != null) return requiredError;

    final emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!emailPattern.hasMatch(value!.trim())) {
      return 'Correo inválido';
    }
    return null;
  }

  static String? usuario(String? value) {
    return required(value, fieldName: 'Usuario');
  }

  static String? contrasena(String? value) {
    final requiredError = required(value, fieldName: 'Contraseña');
    if (requiredError != null) return requiredError;
    if (value!.trim().length < 8) {
      return 'La contraseña debe tener al menos 8 caracteres';
    }
    return null;
  }
}

