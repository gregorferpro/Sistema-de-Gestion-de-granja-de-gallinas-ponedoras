import 'package:flutter/foundation.dart';

import '../models/app_user.dart';
import '../services/api/api_client.dart';
import '../services/api/users_api_service.dart';

class UsersController extends ChangeNotifier {
  UsersController(this._usersApiService);

  final UsersApiService _usersApiService;

  List<AppUser> _users = const [];
  bool _isLoading = false;
  bool _isSaving = false;
  String? _errorMessage;

  String _search = '';
  String _roleFilter = '';
  bool? _activeFilter;

  List<AppUser> get users => _users;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;
  String get search => _search;
  String get roleFilter => _roleFilter;
  bool? get activeFilter => _activeFilter;

  Future<void> loadUsers({
    String search = '',
    String rol = '',
    bool? activo,
  }) async {
    _search = search;
    _roleFilter = rol;
    _activeFilter = activo;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _users = await _usersApiService.getUsers(
        search: _search,
        rol: _roleFilter,
        activo: _activeFilter,
      );
    } on ApiException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'No se pudieron cargar los usuarios';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refresh() {
    return loadUsers(
      search: _search,
      rol: _roleFilter,
      activo: _activeFilter,
    );
  }

  Future<bool> createUser({
    required String usuario,
    required String correo,
    required String nombres,
    required String apellidos,
    required String telefono,
    required String rol,
    required bool activo,
    required String contrasena,
  }) async {
    final user = AppUser(
      id: 0,
      nombre: [
        nombres.trim(),
        apellidos.trim(),
      ].where((value) => value.isNotEmpty).join(' ').trim(),
      usuario: usuario.trim(),
      correo: correo.trim(),
      rol: rol.trim().toUpperCase(),
      nombres: nombres.trim(),
      apellidos: apellidos.trim(),
      telefono: telefono.trim(),
      activo: activo,
      estado: activo ? 'ACTIVE' : 'INACTIVE',
    );
    return _saveUser(user: user, isUpdate: false, contrasena: contrasena);
  }

  Future<bool> updateUser(AppUser user, {String? contrasena}) {
    return _saveUser(user: user, isUpdate: true, contrasena: contrasena);
  }

  Future<bool> deleteUser(int id) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _usersApiService.deleteUser(id);
      _users = _users.where((user) => user.id != id).toList();
      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return false;
    } catch (_) {
      _errorMessage = 'No se pudo eliminar el usuario';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  void clearFilters() {
    _search = '';
    _roleFilter = '';
    _activeFilter = null;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  Future<bool> _saveUser({
    required AppUser user,
    required bool isUpdate,
    String? contrasena,
  }) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final savedUser = isUpdate
          ? await _usersApiService.updateUser(user, contrasena: contrasena)
          : await _usersApiService.createUser(user, contrasena: contrasena ?? '');

      if (isUpdate) {
        _users = _users
            .map((current) => current.id == savedUser.id ? savedUser : current)
            .toList();
      } else {
        _users = [savedUser, ..._users];
      }

      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return false;
    } catch (_) {
      _errorMessage = isUpdate
          ? 'No se pudo actualizar el usuario'
          : 'No se pudo registrar el usuario';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }
}

