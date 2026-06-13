import 'package:shared_preferences/shared_preferences.dart';

import '../../models/client.dart';
import 'api_client.dart';

class ClientsApiService {
  const ClientsApiService(this._apiClient);

  static const String _accessTokenKey = 'access_token';

  final ApiClient _apiClient;

  Future<List<Client>> getClients() async {
    final response = await _apiClient.get(
      '/clients/',
      token: await _accessToken(),
    );

    final data = _extractList(response);
    return data
        .map((item) => Client.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  Future<Client> createClient(Client client) async {
    final response = await _apiClient.post(
      '/clients/',
      body: client.toRequestJson(),
      token: await _accessToken(),
    );

    return Client.fromJson(Map<String, dynamic>.from(response as Map));
  }

  Future<Client> updateClient(Client client) async {
    final response = await _apiClient.put(
      '/clients/${client.id}/',
      body: client.toRequestJson(),
      token: await _accessToken(),
    );

    return Client.fromJson(Map<String, dynamic>.from(response as Map));
  }

  Future<Client> getMyClientProfile() async {
    final response = await _apiClient.get('/clients/me/');
    if (response is! Map) {
      throw const ApiException('Respuesta inválida del servidor');
    }
    return Client.fromJson(Map<String, dynamic>.from(response));
  }

  Future<Client> updateMyClientProfile(Client client) async {
    final response = await _apiClient.patch(
      '/clients/me/',
      body: client.toRequestJson(),
    );
    if (response is! Map) {
      throw const ApiException('Respuesta inválida del servidor');
    }
    return Client.fromJson(Map<String, dynamic>.from(response));
  }

  Future<void> deleteClient(int id) async {
    await _apiClient.delete('/clients/$id/', token: await _accessToken());
  }

  List<dynamic> _extractList(dynamic response) {
    if (response is List) return response;
    if (response is Map && response['results'] is List) {
      return response['results'] as List;
    }
    return const [];
  }

  Future<String> _accessToken() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_accessTokenKey);

    if (token == null || token.isEmpty) {
      throw const ApiException('Sesión expirada. Inicia sesión nuevamente.');
    }

    return token;
  }
}
