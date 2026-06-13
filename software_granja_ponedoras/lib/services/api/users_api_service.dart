import '../../models/app_user.dart';
import 'api_client.dart';

class UsersApiService {
  const UsersApiService(this._apiClient);

  final ApiClient _apiClient;

  Future<List<AppUser>> getUsers({
    String? search,
    String? rol,
    bool? activo,
  }) async {
    final queryParameters = <String, String>{};

    if (search != null && search.trim().isNotEmpty) {
      queryParameters['search'] = search.trim();
    }
    if (rol != null && rol.trim().isNotEmpty) {
      queryParameters['rol'] = rol.trim().toUpperCase();
    }
    if (activo != null) {
      queryParameters['activo'] = activo ? 'True' : 'False';
    }

    final endpoint = _withQuery('/users/', queryParameters);
    final response = await _apiClient.get(endpoint);
    final data = _extractList(response);

    return data
        .map((item) => AppUser.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  Future<AppUser> createUser(AppUser user, {required String contrasena}) async {
    final response = await _apiClient.post(
      '/users/',
      body: user.toRequestJson(contrasena: contrasena),
    );

    return AppUser.fromJson(Map<String, dynamic>.from(response as Map));
  }

  Future<AppUser> updateUser(AppUser user, {String? contrasena}) async {
    final response = await _apiClient.put(
      '/users/${user.id}/',
      body: user.toRequestJson(contrasena: contrasena),
    );

    return AppUser.fromJson(Map<String, dynamic>.from(response as Map));
  }

  Future<void> deleteUser(int id) async {
    await _apiClient.delete('/users/$id/');
  }

  List<dynamic> _extractList(dynamic response) {
    if (response is List) return response;
    if (response is Map && response['results'] is List) {
      return response['results'] as List;
    }
    return const [];
  }

  String _withQuery(String path, Map<String, String> queryParameters) {
    if (queryParameters.isEmpty) return path;
    final uri = Uri(path: path, queryParameters: queryParameters);
    return uri.toString();
  }
}

