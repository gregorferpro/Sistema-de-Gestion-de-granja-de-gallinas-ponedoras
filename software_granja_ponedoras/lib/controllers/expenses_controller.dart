import 'package:flutter/foundation.dart';

import '../models/expense.dart';
import '../services/api/api_client.dart';
import '../services/api/expenses_api_service.dart';

class ExpensesController extends ChangeNotifier {
  ExpensesController(this._expensesApiService);

  final ExpensesApiService _expensesApiService;

  List<Expense> _expenses = const [];
  bool _isLoading = false;
  bool _isSaving = false;
  String? _errorMessage;

  String _search = '';
  String _expenseTypeFilter = '';
  String _stageFilter = '';
  int? _batchIdFilter;
  int? _monthFilter;
  int? _yearFilter;
  String _ordering = '-date';

  List<Expense> get expenses => _expenses;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;
  String get search => _search;
  String get expenseTypeFilter => _expenseTypeFilter;
  String get stageFilter => _stageFilter;
  int? get batchIdFilter => _batchIdFilter;
  int? get monthFilter => _monthFilter;
  int? get yearFilter => _yearFilter;

  Future<void> loadExpenses({
    String search = '',
    String tipoEgreso = '',
    String stage = '',
    int? loteId,
    int? mes,
    int? anio,
    String ordering = '-date',
  }) async {
    _search = search;
    _expenseTypeFilter = tipoEgreso;
    _stageFilter = stage;
    _batchIdFilter = loteId;
    _monthFilter = mes;
    _yearFilter = anio;
    _ordering = ordering;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _expenses = await _expensesApiService.getExpenses(
        search: _search,
        tipoEgreso: _expenseTypeFilter,
        stage: _stageFilter,
        loteId: _batchIdFilter,
        mes: _monthFilter,
        anio: _yearFilter,
        ordering: _ordering,
      );
    } on ApiException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'No se pudieron cargar los egresos';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refresh() {
    return loadExpenses(
      search: _search,
      tipoEgreso: _expenseTypeFilter,
      stage: _stageFilter,
      loteId: _batchIdFilter,
      mes: _monthFilter,
      anio: _yearFilter,
      ordering: _ordering,
    );
  }

  Future<bool> createExpense({
    required DateTime date,
    required String tipoEgreso,
    required String stage,
    required double amount,
    int? loteId,
    String description = '',
  }) async {
    final expense = Expense(
      id: 0,
      date: date,
      tipoEgreso: tipoEgreso.trim().toUpperCase(),
      stage: stage.trim().toUpperCase(),
      amount: amount,
      loteId: loteId,
      description: description,
    );
    return _saveExpense(expense, isUpdate: false);
  }

  Future<bool> updateExpense(Expense expense) {
    return _saveExpense(expense, isUpdate: true);
  }

  Future<bool> deleteExpense(int expenseId) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _expensesApiService.deleteExpense(expenseId);
      _expenses = _expenses.where((item) => item.id != expenseId).toList();
      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return false;
    } catch (_) {
      _errorMessage = 'No se pudo eliminar el egreso';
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

  Future<bool> _saveExpense(Expense expense, {required bool isUpdate}) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final savedExpense = isUpdate
          ? await _expensesApiService.updateExpense(expense)
          : await _expensesApiService.createExpense(expense);

      if (isUpdate) {
        _expenses = _expenses
            .map((item) => item.id == savedExpense.id ? savedExpense : item)
            .toList();
      } else {
        _expenses = [savedExpense, ..._expenses];
      }

      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return false;
    } catch (_) {
      _errorMessage = isUpdate
          ? 'No se pudo actualizar el egreso'
          : 'No se pudo registrar el egreso';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }
}

