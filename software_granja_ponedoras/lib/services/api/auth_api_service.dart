import 'api_client.dart';

class AuthApiService {
  const AuthApiService(this._apiClient);

  final ApiClient _apiClient;

  Future<Map<String, dynamic>> login(String usuario, String contrasena) async {
    final response = await _apiClient.post(
      '/auth/login/',
      body: {'usuario': usuario, 'contrasena': contrasena},
    );

    return _asJsonMap(response);
  }

  Future<Map<String, dynamic>> registerClient({
    required String usuario,
    required String correo,
    required String contrasena,
    String nombres = '',
    String apellidos = '',
    String telefono = '',
    String direccion = '',
    String referencia = '',
    double? latitud,
    double? longitud,
  }) async {
    final response = await _apiClient.post(
      '/auth/register/',
      body: {
        'usuario': usuario.trim(),
        'correo': correo.trim(),
        'contrasena': contrasena,
        'nombres': nombres.trim(),
        'apellidos': apellidos.trim(),
        'telefono': telefono.trim(),
        'direccion': direccion.trim(),
        'referencia': referencia.trim(),
        'latitud': latitud,
        'longitud': longitud,
        'tipo_cliente': 'FINAL_CONSUMER',
      },
    );

    return _asJsonMap(response);
  }

  Future<Map<String, dynamic>> googleLogin(String idToken) async {
    final response = await _apiClient.post(
      '/auth/google/',
      body: {'id_token': idToken},
    );

    return _asJsonMap(response);
  }

  Future<Map<String, dynamic>> getMe(String accessToken) async {
    final response = await _apiClient.get('/auth/me/', token: accessToken);

    return _asJsonMap(response);
  }

  Future<Map<String, dynamic>> requestPasswordReset(String correo) async {
    final response = await _apiClient.post(
      '/auth/contrasena-reset/',
      body: {'correo': correo},
    );
    return _asJsonMap(response);
  }

  Future<Map<String, dynamic>> confirmPasswordReset({
    required String uid,
    required String token,
    required String newPassword,
    String? confirmPassword,
  }) async {
    final response = await _apiClient.post(
      '/auth/contrasena-reset-confirm/',
      body: {
        'uid': uid,
        'token': token,
        'new_password': newPassword,
        if (confirmPassword != null && confirmPassword.isNotEmpty)
          'confirm_password': confirmPassword,
      },
    );
    return _asJsonMap(response);
  }

  Map<String, dynamic> _asJsonMap(dynamic response) {
    if (response is Map) {
      return Map<String, dynamic>.from(response);
    }

    throw const ApiException('Respuesta inválida del servidor');
  }
}


