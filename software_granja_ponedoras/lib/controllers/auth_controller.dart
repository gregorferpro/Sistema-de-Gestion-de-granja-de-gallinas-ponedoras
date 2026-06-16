import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants/app_constants.dart';
import '../models/app_user.dart';
import '../services/api/api_client.dart';
import '../services/api/auth_api_service.dart';

enum AuthStatus { unauthenticated, authenticating, authenticated }

class AuthController extends ChangeNotifier {
  AuthController(this._authApiService, this._apiClient) {
    _apiClient.setUnauthorizedHandler(_handleUnauthorizedFromApi);
  }

  static const String _accessTokenKey = 'access_token';
  static const String _refreshTokenKey = 'refresh_token';
  static const String _userRoleKey = 'user_role';
  static const String _usernameKey = 'usuario';
  static const String _emailKey = 'correo';
  static const String _fullNameKey = 'nombre_completo';
  static const Duration _inactivityTimeout = Duration(minutes: 5);

  final AuthApiService _authApiService;
  final ApiClient _apiClient;

  AuthStatus _status = AuthStatus.unauthenticated;
  AppUser? _currentUser;
  String? _accessToken;
  String? _refreshToken;
  String? _userRole;
  String? _errorMessage;
  bool _isHandlingUnauthorized = false;
  Timer? _inactivityTimer;

  AuthStatus get estado => _status;
  AppUser? get currentUser => _currentUser;
  String? get accessToken => _accessToken;
  String? get refreshToken => _refreshToken;
  String? get userRole => _userRole;
  String? get errorMessage => _errorMessage;
  bool get isLoading => _status == AuthStatus.authenticating;
  bool get isAuthenticated => _status == AuthStatus.authenticated;

  void registerActivity() {
    if (!isAuthenticated) return;
    _restartInactivityTimer();
  }

  String get homePath {
    final rol = (_currentUser?.rol ?? _userRole)?.toUpperCase();

    return switch (rol) {
      AppConstants.roleAdmin => '/admin',
      AppConstants.roleOperator => '/operator',
      AppConstants.roleClient => '/client',
      _ => '/login',
    };
  }

  Future<void> loadSavedSession() async {
    final prefs = await _safePreferences();
    if (prefs == null) return;

    final savedAccessToken = prefs.getString(_accessTokenKey);
    if (savedAccessToken == null || savedAccessToken.isEmpty) return;

    _status = AuthStatus.authenticating;
    _errorMessage = null;
    notifyListeners();

    try {
      final userJson = await _authApiService.getMe(savedAccessToken);
      final user = AppUser.fromJson(_extractUserJson(userJson));

      _accessToken = savedAccessToken;
      _refreshToken = prefs.getString(_refreshTokenKey);
      _currentUser = user;
      _userRole = user.rol;
      _apiClient.setToken(savedAccessToken);
      _status = AuthStatus.authenticated;
      await _saveUserData(prefs, user);
      _restartInactivityTimer();
    } catch (_) {
      await _clearSavedSession(prefs);
      _clearMemorySession();
      _status = AuthStatus.unauthenticated;
      _errorMessage = 'Sesión expirada o no autorizada';
    }

    notifyListeners();
  }

  Future<bool> login({
    required String usernameOrEmail,
    required String contrasena,
  }) async {
    _status = AuthStatus.authenticating;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _authApiService.login(usernameOrEmail, contrasena);
      final accessToken = response['access']?.toString();
      final refreshToken = response['refresh']?.toString();

      if (accessToken == null || accessToken.isEmpty) {
        throw const ApiException('Respuesta inválida del servidor');
      }

      _apiClient.setToken(accessToken);

      final userJson = await _loadUserFromBackendOrLoginResponse(
        accessToken: accessToken,
        loginResponse: response,
      );
      final user = AppUser.fromJson(userJson);

      _accessToken = accessToken;
      _refreshToken = refreshToken;
      _currentUser = user;
      _userRole = user.rol;
      _status = AuthStatus.authenticated;
      _restartInactivityTimer();

      final prefs = await _safePreferences();
      if (prefs != null) {
        await prefs.setString(_accessTokenKey, accessToken);
        if (refreshToken != null && refreshToken.isNotEmpty) {
          await prefs.setString(_refreshTokenKey, refreshToken);
        } else {
          await prefs.remove(_refreshTokenKey);
        }
        await _saveUserData(prefs, user);
      }

      notifyListeners();
      return true;
    } on ApiException catch (error) {
      _clearMemorySession();
      _status = AuthStatus.unauthenticated;
      _errorMessage = _friendlyErrorMessage(error, isLoginAttempt: true);
      notifyListeners();
      return false;
    } catch (_) {
      _clearMemorySession();
      _status = AuthStatus.unauthenticated;
      _errorMessage = 'No se pudo conectar con el servidor';
      notifyListeners();
      return false;
    }
  }

  Future<bool> googleLogin({required String idToken}) async {
    _status = AuthStatus.authenticating;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _authApiService.googleLogin(idToken);
      final accessToken = response['access']?.toString();
      final refreshToken = response['refresh']?.toString();

      if (accessToken == null || accessToken.isEmpty) {
        throw const ApiException('Respuesta inválida del servidor');
      }

      _apiClient.setToken(accessToken);

      final userJson = _extractUserJson(response);
      final user = AppUser.fromJson(userJson);

      _accessToken = accessToken;
      _refreshToken = refreshToken;
      _currentUser = user;
      _userRole = user.rol;
      _status = AuthStatus.authenticated;
      _restartInactivityTimer();

      final prefs = await _safePreferences();
      if (prefs != null) {
        await prefs.setString(_accessTokenKey, accessToken);
        if (refreshToken != null && refreshToken.isNotEmpty) {
          await prefs.setString(_refreshTokenKey, refreshToken);
        } else {
          await prefs.remove(_refreshTokenKey);
        }
        await _saveUserData(prefs, user);
      }

      notifyListeners();
      return true;
    } on ApiException catch (error) {
      _clearMemorySession();
      _status = AuthStatus.unauthenticated;
      _errorMessage = _friendlyGoogleErrorMessage(error.message);
      notifyListeners();
      return false;
    } catch (_) {
      _clearMemorySession();
      _status = AuthStatus.unauthenticated;
      _errorMessage = 'No se pudo iniciar sesión con Google';
      notifyListeners();
      return false;
    }
  }

  Future<bool> registerClient({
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
    _status = AuthStatus.authenticating;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _authApiService.registerClient(
        usuario: usuario,
        correo: correo,
        contrasena: contrasena,
        nombres: nombres,
        apellidos: apellidos,
        telefono: telefono,
        direccion: direccion,
        referencia: referencia,
        latitud: latitud,
        longitud: longitud,
      );
      final accessToken = response['access']?.toString();
      final refreshToken = response['refresh']?.toString();

      if (accessToken == null || accessToken.isEmpty) {
        throw const ApiException('Respuesta inválida del servidor');
      }

      _apiClient.setToken(accessToken);

      final userJson = _extractUserJson(response);
      final user = AppUser.fromJson(userJson);

      _accessToken = accessToken;
      _refreshToken = refreshToken;
      _currentUser = user;
      _userRole = user.rol;
      _status = AuthStatus.authenticated;
      _restartInactivityTimer();

      final prefs = await _safePreferences();
      if (prefs != null) {
        await prefs.setString(_accessTokenKey, accessToken);
        if (refreshToken != null && refreshToken.isNotEmpty) {
          await prefs.setString(_refreshTokenKey, refreshToken);
        } else {
          await prefs.remove(_refreshTokenKey);
        }
        await _saveUserData(prefs, user);
      }

      notifyListeners();
      return true;
    } on ApiException catch (error) {
      _clearMemorySession();
      _status = AuthStatus.unauthenticated;
      _errorMessage = _friendlyErrorMessage(error);
      notifyListeners();
      return false;
    } catch (_) {
      _clearMemorySession();
      _status = AuthStatus.unauthenticated;
      _errorMessage = 'No se pudo completar el registro';
      notifyListeners();
      return false;
    }
  }

  Future<String> requestPasswordReset(String correo) async {
    const genericMessage =
        'Si el correo existe, recibirás instrucciones para recuperar tu contraseña.';

    try {
      await _authApiService.requestPasswordReset(correo);
      return genericMessage;
    } on ApiException catch (error) {
      if (error.statusCode == 400) {
        return 'Revisa los datos ingresados';
      }
      if (error.statusCode == 500) {
        return 'Error interno del servidor';
      }
      if (error.message == 'No se pudo conectar con el servidor') {
        return error.message;
      }
      return genericMessage;
    } catch (_) {
      return 'No se pudo conectar con el servidor';
    }
  }

  Future<String> confirmPasswordReset({
    required String uid,
    required String token,
    required String newPassword,
    required String confirmPassword,
  }) async {
    try {
      final response = await _authApiService.confirmPasswordReset(
        uid: uid,
        token: token,
        newPassword: newPassword,
        confirmPassword: confirmPassword,
      );
      return response['detail']?.toString() ??
          'Contraseña actualizada exitosamente';
    } on ApiException catch (error) {
      if (error.statusCode == 400) {
        return 'Token inválido o datos incorrectos';
      }
      if (error.statusCode == 500) {
        return 'Error interno del servidor';
      }
      if (error.message == 'No se pudo conectar con el servidor') {
        return error.message;
      }
      return error.message;
    } catch (_) {
      return 'No se pudo conectar con el servidor';
    }
  }

  Future<void> logout() async {
    final prefs = await _safePreferences();
    if (prefs != null) {
      await _clearSavedSession(prefs);
    }

    _clearMemorySession();
    _stopInactivityTimer();
    _status = AuthStatus.unauthenticated;
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _apiClient.setUnauthorizedHandler(null);
    _stopInactivityTimer();
    super.dispose();
  }

  Future<Map<String, dynamic>> _loadUserFromBackendOrLoginResponse({
    required String accessToken,
    required Map<String, dynamic> loginResponse,
  }) async {
    try {
      final meResponse = await _authApiService.getMe(accessToken);
      return _extractUserJson(meResponse);
    } on ApiException {
      return _extractUserJson(loginResponse);
    }
  }

  Map<String, dynamic> _extractUserJson(Map<String, dynamic> response) {
    final user = response['user'];
    if (user is Map) {
      return Map<String, dynamic>.from(user);
    }
    return response;
  }

  Future<void> _handleUnauthorizedFromApi() async {
    if (_isHandlingUnauthorized) return;
    _isHandlingUnauthorized = true;

    try {
      final prefs = await _safePreferences();
      if (prefs != null) {
        await _clearSavedSession(prefs);
      }
      _clearMemorySession();
      _stopInactivityTimer();
      _status = AuthStatus.unauthenticated;
      _errorMessage = 'Sesión expirada o no autorizada';
      notifyListeners();
    } finally {
      _isHandlingUnauthorized = false;
    }
  }

  String _friendlyErrorMessage(
    ApiException error, {
    bool isLoginAttempt = false,
  }) {
    if (error.message == 'No se pudo conectar con el servidor') {
      return error.message;
    }
    if (isLoginAttempt &&
        (error.statusCode == 400 || error.statusCode == 401)) {
      return 'Usuario o contraseña incorrectos';
    }
    if (error.statusCode == 400) {
      return 'Revisa los datos ingresados';
    }
    if (error.statusCode == 401) {
      return 'Sesión expirada o no autorizada';
    }
    if (error.statusCode == 403) {
      return 'No tienes permisos para realizar esta acción';
    }
    if (error.statusCode == 500) {
      return 'Error interno del servidor';
    }
    if (error.statusCode == 404) {
      return 'Usuario o contraseña incorrectos';
    }
    return error.message;
  }

  String _friendlyGoogleErrorMessage(String rawMessage) {
    final message = rawMessage.trim();
    if (message.isEmpty) {
      return 'No se pudo iniciar sesión con Google';
    }

    final normalized = message.toLowerCase();
    if (normalized.contains('token de google inválido') ||
        normalized.contains('token de google inválido') ||
        normalized.contains('expirado')) {
      return 'Google devolvió un token inválido o vencido. Intenta de nuevo y verifica el CLIENT_ID web.';
    }
    if (normalized.contains('oauth no está configurado') ||
        normalized.contains('oauth no está configurado')) {
      return 'Google OAuth no está configurado en backend. Revisa GOOGLE_CLIENT_ID en el .env del servidor.';
    }

    return message;
  }

  Future<void> _saveUserData(SharedPreferences prefs, AppUser user) async {
    await prefs.setString(_userRoleKey, user.rol);
    await prefs.setString(_usernameKey, user.usuario);
    await prefs.setString(_emailKey, user.correo);
    await prefs.setString(_fullNameKey, user.nombre);
  }

  Future<void> _clearSavedSession(SharedPreferences prefs) async {
    await prefs.remove(_accessTokenKey);
    await prefs.remove(_refreshTokenKey);
    await prefs.remove(_userRoleKey);
    await prefs.remove(_usernameKey);
    await prefs.remove(_emailKey);
    await prefs.remove(_fullNameKey);
  }

  void _clearMemorySession() {
    _currentUser = null;
    _accessToken = null;
    _refreshToken = null;
    _userRole = null;
    _apiClient.clearToken();
  }

  void _restartInactivityTimer() {
    _inactivityTimer?.cancel();
    _inactivityTimer = Timer(_inactivityTimeout, () async {
      if (!isAuthenticated) return;

      final prefs = await _safePreferences();
      if (prefs != null) {
        await _clearSavedSession(prefs);
      }
      _clearMemorySession();
      _stopInactivityTimer();
      _status = AuthStatus.unauthenticated;
      _errorMessage = 'Sesión cerrada por inactividad';
      notifyListeners();
    });
  }

  void _stopInactivityTimer() {
    _inactivityTimer?.cancel();
    _inactivityTimer = null;
  }

  Future<SharedPreferences?> _safePreferences() async {
    try {
      return await SharedPreferences.getInstance();
    } catch (_) {
      return null;
    }
  }
}



