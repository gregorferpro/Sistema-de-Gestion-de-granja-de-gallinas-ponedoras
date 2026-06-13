import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/api_constants.dart';

class ApiClient {
  ApiClient({http.Client? httpClient})
    : _httpClient = httpClient ?? http.Client();

  static const Duration _requestTimeout = Duration(seconds: 12);
  static const String _accessTokenKey = 'access_token';
  static const String _refreshTokenKey = 'refresh_token';

  final http.Client _httpClient;
  String? _accessToken;
  UnauthorizedCallback? _onUnauthorized;
  bool _isNotifyingUnauthorized = false;
  Future<bool>? _refreshingTokenFuture;

  void setToken(String? token) {
    _accessToken = token;
  }

  void clearToken() {
    _accessToken = null;
  }

  void setUnauthorizedHandler(UnauthorizedCallback? callback) {
    _onUnauthorized = callback;
  }

  Future<dynamic> get(String endpoint, {String? token}) {
    return _send('GET', endpoint, token: token);
  }

  Future<dynamic> post(
    String endpoint, {
    Map<String, dynamic>? body,
    String? token,
  }) {
    return _send('POST', endpoint, body: body, token: token);
  }

  Future<dynamic> put(
    String endpoint, {
    Map<String, dynamic>? body,
    String? token,
  }) {
    return _send('PUT', endpoint, body: body, token: token);
  }

  Future<dynamic> patch(
    String endpoint, {
    Map<String, dynamic>? body,
    String? token,
  }) {
    return _send('PATCH', endpoint, body: body, token: token);
  }

  Future<dynamic> delete(String endpoint, {String? token}) {
    return _send('DELETE', endpoint, token: token);
  }

  Future<dynamic> _send(
    String method,
    String endpoint, {
    Map<String, dynamic>? body,
    String? token,
  }) async {
    final normalizedEndpoint = endpoint.startsWith('/')
        ? endpoint.substring(1)
        : endpoint;
    final uri = Uri.parse(ApiConstants.baseUrl).resolve(normalizedEndpoint);
    final requestToken = token ?? _accessToken;
    final hasAuthToken =
        requestToken != null && requestToken.trim().isNotEmpty;
    final authToken = hasAuthToken ? requestToken.trim() : null;
    final headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (authToken != null) 'Authorization': 'Bearer $authToken',
    };

    try {
      final response = await _performRequest(
        method,
        uri,
        headers: headers,
        body: body,
      );

      final isRefreshEndpoint = normalizedEndpoint == 'auth/refresh/';
      if (response.statusCode == 401 && hasAuthToken && !isRefreshEndpoint) {
        final refreshed = await _tryRefreshToken();
        if (refreshed) {
          final retryToken = _accessToken?.trim();
          final retryHeaders = <String, String>{
            'Accept': 'application/json',
            'Content-Type': 'application/json',
            if (retryToken != null && retryToken.isNotEmpty)
              'Authorization': 'Bearer $retryToken',
          };
          final retryResponse = await _performRequest(
            method,
            uri,
            headers: retryHeaders,
            body: body,
          );
          return _handleResponse(
            retryResponse,
            hadAuthorizationToken:
                retryToken != null && retryToken.isNotEmpty,
            notifyUnauthorizedOn401: true,
          );
        }
        await _notifyUnauthorized();
      }

      return _handleResponse(
        response,
        hadAuthorizationToken: hasAuthToken,
        notifyUnauthorizedOn401: false,
      );
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException('No se pudo conectar con el servidor');
    } on http.ClientException {
      throw const ApiException('No se pudo conectar con el servidor');
    } catch (_) {
      throw const ApiException('No se pudo conectar con el servidor');
    }
  }

  Future<http.Response> _performRequest(
    String method,
    Uri uri, {
    required Map<String, String> headers,
    Map<String, dynamic>? body,
  }) {
    return switch (method) {
      'GET' => _httpClient.get(uri, headers: headers).timeout(_requestTimeout),
      'POST' => _httpClient
          .post(uri, headers: headers, body: jsonEncode(body ?? {}))
          .timeout(_requestTimeout),
      'PUT' => _httpClient
          .put(uri, headers: headers, body: jsonEncode(body ?? {}))
          .timeout(_requestTimeout),
      'PATCH' => _httpClient
          .patch(uri, headers: headers, body: jsonEncode(body ?? {}))
          .timeout(_requestTimeout),
      'DELETE' =>
        _httpClient.delete(uri, headers: headers).timeout(_requestTimeout),
      _ => throw ApiException('Metodo HTTP no soportado: $method'),
    };
  }

  Future<bool> _tryRefreshToken() {
    final pending = _refreshingTokenFuture;
    if (pending != null) return pending;

    final future = _refreshTokenInternal();
    _refreshingTokenFuture = future;
    future.whenComplete(() {
      if (identical(_refreshingTokenFuture, future)) {
        _refreshingTokenFuture = null;
      }
    });
    return future;
  }

  Future<bool> _refreshTokenInternal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final refreshToken = prefs.getString(_refreshTokenKey)?.trim();
      if (refreshToken == null || refreshToken.isEmpty) return false;

      final refreshUri = Uri.parse(
        ApiConstants.baseUrl,
      ).resolve('auth/refresh/');
      final response = await _httpClient
          .post(
            refreshUri,
            headers: const {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({'refresh': refreshToken}),
          )
          .timeout(_requestTimeout);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        return false;
      }

      final decoded = _decodeJsonBody(response.body.trim());
      if (decoded is! Map) return false;

      final payload = Map<String, dynamic>.from(decoded);
      final newAccess = payload['access']?.toString().trim() ?? '';
      if (newAccess.isEmpty) return false;

      _accessToken = newAccess;
      await prefs.setString(_accessTokenKey, newAccess);

      final newRefresh = payload['refresh']?.toString().trim();
      if (newRefresh != null && newRefresh.isNotEmpty) {
        await prefs.setString(_refreshTokenKey, newRefresh);
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  dynamic _handleResponse(
    http.Response response, {
    required bool hadAuthorizationToken,
    required bool notifyUnauthorizedOn401,
  }) {
    final statusCode = response.statusCode;
    final body = response.body.trim();
    final decodedBody = _decodeJsonBody(body);

    if (statusCode >= 200 && statusCode < 300) {
      if (body.isNotEmpty && decodedBody == null) {
        throw const ApiException('Respuesta invalida del servidor');
      }
      return decodedBody;
    }

    final defaultMessage = _defaultErrorMessage(statusCode);
    final message = decodedBody is Map<String, dynamic>
        ? _extractErrorMessageFromMap(decodedBody, defaultMessage)
        : defaultMessage;

    if (statusCode == 401 &&
        hadAuthorizationToken &&
        notifyUnauthorizedOn401) {
      unawaited(_notifyUnauthorized());
    }

    throw ApiException(message, statusCode: statusCode);
  }

  Future<void> _notifyUnauthorized() async {
    final callback = _onUnauthorized;
    if (callback == null || _isNotifyingUnauthorized) return;

    _isNotifyingUnauthorized = true;
    try {
      await callback();
    } catch (_) {
      // Keep API flow stable even if callback fails.
    } finally {
      _isNotifyingUnauthorized = false;
    }
  }

  String _defaultErrorMessage(int statusCode) {
    return switch (statusCode) {
      400 => 'Revisa los datos ingresados',
      401 => 'Sesion expirada o no autorizada',
      403 => 'No tienes permisos para realizar esta accion',
      500 => 'Error interno del servidor',
      _ => 'Error HTTP $statusCode',
    };
  }

  String _extractErrorMessageFromMap(
    Map<String, dynamic> payload,
    String defaultMessage,
  ) {
    final detail = payload['detail']?.toString();
    if (detail != null && detail.trim().isNotEmpty) return detail;

    final error = payload['error']?.toString();
    if (error != null && error.trim().isNotEmpty) return error;

    final message = payload['mensaje']?.toString();
    if (message != null && message.trim().isNotEmpty) return message;

    for (final entry in payload.entries) {
      final key = entry.key;
      final value = entry.value;

      if (value is List && value.isNotEmpty) {
        return '${_prettyFieldName(key)}: ${value.first}';
      }
      if (value is String && value.trim().isNotEmpty) {
        return '${_prettyFieldName(key)}: $value';
      }
    }

    return defaultMessage;
  }

  String _prettyFieldName(String fieldName) {
    return fieldName.replaceAll('_', ' ');
  }

  dynamic _decodeJsonBody(String body) {
    if (body.isEmpty) return null;

    try {
      return jsonDecode(body);
    } on FormatException {
      return null;
    }
  }
}

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() {
    if (statusCode == null) return message;
    return '[$statusCode] $message';
  }
}

typedef UnauthorizedCallback = FutureOr<void> Function();
