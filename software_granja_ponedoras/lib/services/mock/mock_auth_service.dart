import '../../core/constants/app_constants.dart';
import '../../models/app_user.dart';

class MockAuthService {
  final List<_MockAuthAccount> _accounts = const [
    _MockAuthAccount(
      contrasena: 'admin123',
      user: AppUser(
        id: 1,
        nombre: 'Administrador General',
        usuario: 'admin',
        correo: 'admin@granja.local',
        rol: AppConstants.roleAdmin,
        estado: 'ACTIVE',
      ),
    ),
    _MockAuthAccount(
      contrasena: 'operador123',
      user: AppUser(
        id: 2,
        nombre: 'Operador de Producción',
        usuario: 'operador',
        correo: 'operador@granja.local',
        rol: AppConstants.roleOperator,
        estado: 'ACTIVE',
      ),
    ),
    _MockAuthAccount(
      contrasena: 'cliente123',
      user: AppUser(
        id: 3,
        nombre: 'Cliente Demo',
        usuario: 'cliente',
        correo: 'cliente@correo.local',
        rol: AppConstants.roleClient,
        estado: 'ACTIVE',
      ),
    ),
  ];

  Future<AppUser?> login({
    required String usernameOrEmail,
    required String contrasena,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 450));

    for (final account in _accounts) {
      final user = account.user;
      final matchesUsername =
          user.usuario.toLowerCase() == usernameOrEmail.toLowerCase();
      final matchesEmail =
          user.correo.toLowerCase() == usernameOrEmail.toLowerCase();
      final matchesPassword = account.contrasena == contrasena;

      if ((matchesUsername || matchesEmail) &&
          matchesPassword &&
          user.estado == 'ACTIVE') {
        return user;
      }
    }

    return null;
  }
}

class _MockAuthAccount {
  const _MockAuthAccount({required this.user, required this.contrasena});

  final AppUser user;
  final String contrasena;
}

