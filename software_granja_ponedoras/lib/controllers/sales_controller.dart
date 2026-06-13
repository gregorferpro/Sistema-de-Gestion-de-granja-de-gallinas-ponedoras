import 'package:flutter/foundation.dart';

import '../models/sale.dart';
import '../models/sale_detail.dart';
import '../services/api/api_client.dart';
import '../services/api/sales_api_service.dart';

class SalesController extends ChangeNotifier {
  SalesController(this._salesApiService);

  final SalesApiService _salesApiService;

  List<Sale> _sales = const [];
  bool _isLoading = false;
  bool _isSaving = false;
  String? _errorMessage;
  String _search = '';

  List<Sale> get sales => _sales;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;
  String get search => _search;

  Future<void> loadSales({String search = ''}) async {
    _search = search;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _sales = await _salesApiService.getSales(
        search: _search,
        ordering: '-date',
      );
    } on ApiException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'No se pudieron cargar las ventas';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refresh() {
    return loadSales(search: _search);
  }

  Future<bool> createDirectSale({
    required int clienteId,
    required DateTime date,
    required String metodoPago,
    required String categoriaHuevo,
    required int quantity,
    required double precioUnitario,
  }) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final sale = await _salesApiService.createSale(
        clienteId: clienteId,
        date: date,
        metodoPago: metodoPago,
        origin: 'DIRECT',
        detalles: [
          SaleDetail(
            id: 0,
            categoriaHuevo: categoriaHuevo,
            quantity: quantity,
            precioUnitario: precioUnitario,
            subtotal: quantity * precioUnitario,
          ),
        ],
      );
      _sales = [sale, ..._sales];
      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return false;
    } catch (_) {
      _errorMessage = 'No se pudo registrar la venta';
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
}

