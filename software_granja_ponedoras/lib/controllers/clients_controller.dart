import 'package:flutter/foundation.dart';

import '../models/client.dart';
import '../services/api/api_client.dart';
import '../services/api/clients_api_service.dart';

class ClientsController extends ChangeNotifier {
  ClientsController(this._clientsApiService);

  final ClientsApiService _clientsApiService;

  List<Client> _clients = const [];
  bool _isLoading = false;
  bool _isSaving = false;
  String? _errorMessage;

  List<Client> get clients => _clients;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;

  Future<void> loadClients() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _clients = await _clientsApiService.getClients();
    } on ApiException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'No se pudieron cargar los clientes';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> createClient({
    required String nombre,
    required String telefono,
    required String correo,
    required String direccion,
    required String tipoCliente,
  }) async {
    return _saveClient(
      Client(
        id: 0,
        nombre: nombre,
        telefono: telefono,
        correo: correo,
        direccion: direccion,
        tipoCliente: tipoCliente,
      ),
      isUpdate: false,
    );
  }

  Future<bool> updateClient(Client client) {
    return _saveClient(client, isUpdate: true);
  }

  Future<bool> deleteClient(int id) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _clientsApiService.deleteClient(id);
      _clients = _clients.where((client) => client.id != id).toList();
      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return false;
    } catch (_) {
      _errorMessage = 'No se pudo eliminar el cliente';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  Future<bool> _saveClient(Client client, {required bool isUpdate}) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final savedClient = isUpdate
          ? await _clientsApiService.updateClient(client)
          : await _clientsApiService.createClient(client);

      if (isUpdate) {
        _clients = _clients
            .map(
              (current) => current.id == savedClient.id ? savedClient : current,
            )
            .toList();
      } else {
        _clients = [savedClient, ..._clients];
      }

      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return false;
    } catch (_) {
      _errorMessage = isUpdate
          ? 'No se pudo actualizar el cliente'
          : 'No se pudo registrar el cliente';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }
}

