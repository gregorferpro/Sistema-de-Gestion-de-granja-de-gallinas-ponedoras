import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/inventory_controller.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../core/widgets/custom_button.dart';
import '../../core/widgets/custom_dropdown.dart';
import '../../core/widgets/custom_text_field.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/section_title.dart';
import '../../models/egg_inventory.dart';
import '../../models/egg_movement.dart';
import '../../models/equipment.dart';
import '../../models/supply.dart';
import '../../models/supply_movement.dart';

class InventoryPage extends StatefulWidget {
  const InventoryPage({super.key});

  @override
  State<InventoryPage> createState() => _InventoryPageState();
}

class _InventoryPageState extends State<InventoryPage> {
  static const Map<String, String> _eggCategoryLabels = {
    'FIRST': 'Primera',
    'SECOND': 'Segunda',
    'THIRD': 'Tercera',
    'FOURTH': 'Cuarta',
    'FIFTH': 'Quinta',
    'CRACKED': 'Picado',
    'STAINED': 'Manchado',
    'EXTRA': 'Extra',
  };

  static const Map<String, String> _movementTypeLabels = {
    'IN': 'Entrada',
    'OUT': 'Salida',
    'ADJUSTMENT': 'Ajuste',
  };

  static const Map<String, String> _movementSourceLabels = {
    'PRODUCTION': 'Produccion',
    'SALE': 'Venta',
    'ORDER': 'Pedido',
    'MANUAL': 'Manual',
  };

  static const Map<String, String> _equipmentStatusLabels = {
    'AVAILABLE': 'Disponible',
    'IN_USE': 'En uso',
    'MAINTENANCE': 'Mantenimiento',
    'DAMAGED': 'Danado',
  };

  final _eggMovementFormKey = GlobalKey<FormState>();
  final _supplyFormKey = GlobalKey<FormState>();
  final _supplyMovementFormKey = GlobalKey<FormState>();
  final _equipmentFormKey = GlobalKey<FormState>();

  final _eggDateController = TextEditingController();
  final _eggQuantityController = TextEditingController();
  final _eggDescriptionController = TextEditingController();
  final _eggSearchController = TextEditingController();

  final _supplyNameController = TextEditingController();
  final _supplyCategoryController = TextEditingController();
  final _supplyUnitController = TextEditingController();
  final _supplyCurrentStockController = TextEditingController();
  final _supplyMinimumStockController = TextEditingController();
  final _supplySearchController = TextEditingController();

  final _supplyMovementDateController = TextEditingController();
  final _supplyMovementQuantityController = TextEditingController();
  final _supplyMovementDescriptionController = TextEditingController();
  final _supplyMovementSearchController = TextEditingController();

  final _equipmentNameController = TextEditingController();
  final _equipmentTypeController = TextEditingController();
  final _equipmentQuantityController = TextEditingController();
  final _equipmentPurchaseDateController = TextEditingController();
  final _equipmentObservationController = TextEditingController();
  final _equipmentSearchController = TextEditingController();

  int _selectedSection = 0;

  DateTime? _selectedEggDate;
  String _selectedEggCategory = 'FIRST';
  String _selectedEggMovementType = 'IN';
  String _selectedEggSource = 'MANUAL';

  Supply? _editingSupply;
  SupplyMovement? _editingSupplyMovement;
  Equipment? _editingEquipment;

  int? _selectedSupplyId;
  DateTime? _selectedSupplyMovementDate;
  String _selectedSupplyMovementType = 'IN';

  DateTime? _selectedEquipmentPurchaseDate;
  String _selectedEquipmentStatus = 'AVAILABLE';

  @override
  void initState() {
    super.initState();
    _eggSearchController.addListener(() => setState(() {}));
    _supplySearchController.addListener(() => setState(() {}));
    _supplyMovementSearchController.addListener(() => setState(() {}));
    _equipmentSearchController.addListener(() => setState(() {}));

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<InventoryController>().loadInitialData();
    });
  }

  @override
  void dispose() {
    _eggDateController.dispose();
    _eggQuantityController.dispose();
    _eggDescriptionController.dispose();
    _eggSearchController.dispose();
    _supplyNameController.dispose();
    _supplyCategoryController.dispose();
    _supplyUnitController.dispose();
    _supplyCurrentStockController.dispose();
    _supplyMinimumStockController.dispose();
    _supplySearchController.dispose();
    _supplyMovementDateController.dispose();
    _supplyMovementQuantityController.dispose();
    _supplyMovementDescriptionController.dispose();
    _supplyMovementSearchController.dispose();
    _equipmentNameController.dispose();
    _equipmentTypeController.dispose();
    _equipmentQuantityController.dispose();
    _equipmentPurchaseDateController.dispose();
    _equipmentObservationController.dispose();
    _equipmentSearchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      rol: AppConstants.roleAdmin,
      selectedPath: '/admin/inventory',
      title: 'Inventario',
      child: Consumer<InventoryController>(
        builder: (context, inventoryController, _) {
          final filteredEggMovements = _filterEggMovements(
            inventoryController.eggMovements,
          );
          final filteredSupplies = _filterSupplies(
            inventoryController.supplies,
          );
          final filteredSupplyMovements = _filterSupplyMovements(
            inventoryController.supplyMovements,
            inventoryController.supplies,
          );
          final filteredEquipment = _filterEquipment(
            inventoryController.equipment,
          );

          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionTitle(
                  title: 'Inventario',
                  subtitle:
                      'Controla stock, precios y recursos operativos de la granja.',
                ),
                if (inventoryController.errorMessage != null) ...[
                  const SizedBox(height: 16),
                  _ErrorBanner(
                    message: inventoryController.errorMessage!,
                    onRetry: inventoryController.refresh,
                    onClose: inventoryController.clearError,
                  ),
                ],
                const SizedBox(height: 16),
                _InventorySummary(
                  eggCategories: inventoryController.eggInventory.length,
                  supplies: inventoryController.supplies.length,
                  equipment: inventoryController.equipment.length,
                ),
                const SizedBox(height: 16),
                _LowStockAlerts(
                  lowEggItems: inventoryController.lowStockEggInventory,
                  lowSupplyItems: inventoryController.lowStockSupplies,
                  categoriaHuevoLabel: _eggLabel,
                ),
                const SizedBox(height: 16),
                SegmentedButton<int>(
                  segments: const [
                    ButtonSegment(
                      value: 0,
                      icon: Icon(Icons.egg_alt_rounded),
                      label: Text('Huevos'),
                    ),
                    ButtonSegment(
                      value: 1,
                      icon: Icon(Icons.science_outlined),
                      label: Text('Insumos'),
                    ),
                    ButtonSegment(
                      value: 2,
                      icon: Icon(Icons.precision_manufacturing_rounded),
                      label: Text('Equipos'),
                    ),
                  ],
                  selected: {_selectedSection},
                  onSelectionChanged: (selection) {
                    setState(() => _selectedSection = selection.first);
                  },
                ),
                const SizedBox(height: 18),
                if (_selectedSection == 0)
                  _buildEggSection(inventoryController, filteredEggMovements)
                else if (_selectedSection == 1)
                  _buildSuppliesSection(
                    inventoryController,
                    filteredSupplies,
                    filteredSupplyMovements,
                  )
                else
                  _buildEquipmentSection(
                    inventoryController,
                    filteredEquipment,
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildEggSection(
    InventoryController controller,
    List<EggMovement> filteredEggMovements,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 1080;

        final form = _EggMovementForm(
          formKey: _eggMovementFormKey,
          dateController: _eggDateController,
          quantityController: _eggQuantityController,
          descriptionController: _eggDescriptionController,
          selectedCategory: _selectedEggCategory,
          selectedMovementType: _selectedEggMovementType,
          selectedSource: _selectedEggSource,
          isSaving: controller.isSaving,
          categoryLabels: _eggCategoryLabels,
          movementTypeLabels: _movementTypeLabels,
          sourceLabels: _movementSourceLabels,
          onCategoryChanged: _setEggCategory,
          onMovementTypeChanged: _setEggMovementType,
          onSourceChanged: _setEggSource,
          onPickDate: _pickEggDate,
          onSubmit: () => _submitEggMovement(controller),
          onClear: _clearEggMovementForm,
        );

        final panels = Column(
          children: [
            _EggInventoryPanel(
              inventory: controller.eggInventory,
              isLoading: controller.isLoading,
              isSaving: controller.isSaving,
              onEditPrice: (item) => _editEggPrice(controller, item),
            ),
            const SizedBox(height: 16),
            _EggMovementsPanel(
              movements: filteredEggMovements,
              searchController: _eggSearchController,
              isLoading: controller.isLoading,
              categoriaHuevoLabel: _eggLabel,
              movementTypeLabels: _movementTypeLabels,
              sourceLabels: _movementSourceLabels,
            ),
          ],
        );

        if (isDesktop) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: 420, child: form),
              const SizedBox(width: 18),
              Expanded(child: panels),
            ],
          );
        }

        return Column(children: [form, const SizedBox(height: 16), panels]);
      },
    );
  }

  Widget _buildSuppliesSection(
    InventoryController controller,
    List<Supply> filteredSupplies,
    List<SupplyMovement> filteredSupplyMovements,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 1120;

        final forms = Column(
          children: [
            _SupplyForm(
              formKey: _supplyFormKey,
              nameController: _supplyNameController,
              categoryController: _supplyCategoryController,
              unitController: _supplyUnitController,
              currentStockController: _supplyCurrentStockController,
              minimumStockController: _supplyMinimumStockController,
              editingSupply: _editingSupply,
              isSaving: controller.isSaving,
              onSubmit: () => _submitSupply(controller),
              onClear: _clearSupplyForm,
            ),
            const SizedBox(height: 16),
            _SupplyMovementForm(
              formKey: _supplyMovementFormKey,
              supplies: controller.supplies,
              dateController: _supplyMovementDateController,
              quantityController: _supplyMovementQuantityController,
              descriptionController: _supplyMovementDescriptionController,
              selectedSupplyId: _selectedSupplyId,
              selectedMovementType: _selectedSupplyMovementType,
              editingMovement: _editingSupplyMovement,
              isSaving: controller.isSaving,
              movementTypeLabels: _movementTypeLabels,
              onSupplyChanged: _setSupplyId,
              onMovementTypeChanged: _setSupplyMovementType,
              onPickDate: _pickSupplyMovementDate,
              onSubmit: () => _submitSupplyMovement(controller),
              onClear: _clearSupplyMovementForm,
            ),
          ],
        );

        final panels = Column(
          children: [
            _SuppliesPanel(
              supplies: filteredSupplies,
              searchController: _supplySearchController,
              isLoading: controller.isLoading,
              onRefresh: controller.refresh,
              onEdit: _startEditSupply,
              onDelete: (supply) => _deleteSupply(controller, supply),
            ),
            const SizedBox(height: 16),
            _SupplyMovementsPanel(
              movements: filteredSupplyMovements,
              supplies: controller.supplies,
              searchController: _supplyMovementSearchController,
              isLoading: controller.isLoading,
              movementTypeLabels: _movementTypeLabels,
              onEdit: _startEditSupplyMovement,
              onDelete: (movement) =>
                  _deleteSupplyMovement(controller, movement),
            ),
          ],
        );

        if (isDesktop) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: 430, child: forms),
              const SizedBox(width: 18),
              Expanded(child: panels),
            ],
          );
        }

        return Column(children: [forms, const SizedBox(height: 16), panels]);
      },
    );
  }

  Widget _buildEquipmentSection(
    InventoryController controller,
    List<Equipment> filteredEquipment,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 1080;

        final form = _EquipmentForm(
          formKey: _equipmentFormKey,
          nameController: _equipmentNameController,
          typeController: _equipmentTypeController,
          quantityController: _equipmentQuantityController,
          purchaseDateController: _equipmentPurchaseDateController,
          observationController: _equipmentObservationController,
          selectedStatus: _selectedEquipmentStatus,
          editingEquipment: _editingEquipment,
          statusLabels: _equipmentStatusLabels,
          isSaving: controller.isSaving,
          onStatusChanged: _setEquipmentStatus,
          onPickPurchaseDate: _pickEquipmentPurchaseDate,
          onSubmit: () => _submitEquipment(controller),
          onClear: _clearEquipmentForm,
        );

        final panel = _EquipmentPanel(
          equipment: filteredEquipment,
          searchController: _equipmentSearchController,
          statusLabels: _equipmentStatusLabels,
          isLoading: controller.isLoading,
          onRefresh: controller.refresh,
          onEdit: _startEditEquipment,
          onDelete: (equipment) => _deleteEquipment(controller, equipment),
        );

        if (isDesktop) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: 430, child: form),
              const SizedBox(width: 18),
              Expanded(child: panel),
            ],
          );
        }

        return Column(children: [form, const SizedBox(height: 16), panel]);
      },
    );
  }

  List<EggMovement> _filterEggMovements(List<EggMovement> values) {
    final query = _eggSearchController.text.trim().toLowerCase();
    if (query.isEmpty) return values;

    return values.where((item) {
      final categoriaHuevoLabel = _eggLabel(item.categoria).toLowerCase();
      final movementTypeLabel =
          (_movementTypeLabels[item.tipoMovimiento] ?? item.tipoMovimiento)
              .toLowerCase();
      final sourceLabel = (_movementSourceLabels[item.origen] ?? item.origen)
          .toLowerCase();

      return item.categoria.toLowerCase().contains(query) ||
          categoriaHuevoLabel.contains(query) ||
          item.description.toLowerCase().contains(query) ||
          movementTypeLabel.contains(query) ||
          sourceLabel.contains(query) ||
          Formatters.date(item.date).contains(query);
    }).toList();
  }

  List<Supply> _filterSupplies(List<Supply> values) {
    final query = _supplySearchController.text.trim().toLowerCase();
    if (query.isEmpty) return values;

    return values.where((item) {
      return item.nombre.toLowerCase().contains(query) ||
          item.categoria.toLowerCase().contains(query) ||
          item.unit.toLowerCase().contains(query);
    }).toList();
  }

  List<SupplyMovement> _filterSupplyMovements(
    List<SupplyMovement> movements,
    List<Supply> supplies,
  ) {
    final lookup = {for (final supply in supplies) supply.id: supply.nombre};
    final query = _supplyMovementSearchController.text.trim().toLowerCase();
    if (query.isEmpty) return movements;

    return movements.where((item) {
      final supplyName = lookup[item.supply]?.toLowerCase() ?? '';
      final movementTypeLabel =
          (_movementTypeLabels[item.tipoMovimiento] ?? item.tipoMovimiento)
              .toLowerCase();

      return supplyName.contains(query) ||
          item.description.toLowerCase().contains(query) ||
          movementTypeLabel.contains(query) ||
          Formatters.date(item.date).contains(query);
    }).toList();
  }

  List<Equipment> _filterEquipment(List<Equipment> values) {
    final query = _equipmentSearchController.text.trim().toLowerCase();
    if (query.isEmpty) return values;

    return values.where((item) {
      final estadoLabel = (_equipmentStatusLabels[item.estado] ?? item.estado)
          .toLowerCase();
      return item.nombre.toLowerCase().contains(query) ||
          item.tipoEquipo.toLowerCase().contains(query) ||
          item.observation.toLowerCase().contains(query) ||
          estadoLabel.contains(query);
    }).toList();
  }

  Future<void> _submitEggMovement(InventoryController controller) async {
    if (!_eggMovementFormKey.currentState!.validate()) return;
    if (_selectedEggDate == null) {
      _showMessage('La fecha es obligatoria', isError: true);
      return;
    }

    final movement = EggMovement(
      id: 0,
      date: _selectedEggDate!,
      tipoMovimiento: _selectedEggMovementType,
      categoria: _selectedEggCategory,
      quantity: int.parse(_eggQuantityController.text.trim()),
      description: _eggDescriptionController.text.trim(),
      origen: _selectedEggSource,
    );

    final success = await controller.createEggMovement(movement);
    if (!mounted) return;

    if (success) {
      _showMessage('Movimiento de huevos registrado correctamente');
      _clearEggMovementForm();
      return;
    }

    _showMessage(
      controller.errorMessage ?? 'No se pudo registrar el movimiento de huevos',
      isError: true,
    );
  }

  Future<void> _submitSupply(InventoryController controller) async {
    if (!_supplyFormKey.currentState!.validate()) return;

    final stockActual = double.parse(
      _supplyCurrentStockController.text.trim().replaceAll(',', '.'),
    );
    final stockMinimo = double.parse(
      _supplyMinimumStockController.text.trim().replaceAll(',', '.'),
    );

    final supply = Supply(
      id: _editingSupply?.id ?? 0,
      nombre: _supplyNameController.text.trim(),
      categoria: _supplyCategoryController.text.trim(),
      unit: _supplyUnitController.text.trim(),
      stockActual: stockActual,
      stockMinimo: stockMinimo,
      stockBajo: _editingSupply?.stockBajo ?? false,
      creadoEn: _editingSupply?.creadoEn,
      actualizadoEn: _editingSupply?.actualizadoEn,
    );

    final success = _editingSupply == null
        ? await controller.createSupply(supply)
        : await controller.updateSupply(supply);
    if (!mounted) return;

    if (success) {
      _showMessage(
        _editingSupply == null
            ? 'Insumo registrado correctamente'
            : 'Insumo actualizado correctamente',
      );
      _clearSupplyForm();
      return;
    }

    _showMessage(
      controller.errorMessage ?? 'No se pudo guardar el insumo',
      isError: true,
    );
  }

  Future<void> _submitSupplyMovement(InventoryController controller) async {
    if (!_supplyMovementFormKey.currentState!.validate()) return;

    final supplyId =
        _selectedSupplyId ??
        (controller.supplies.isNotEmpty ? controller.supplies.first.id : null);
    if (supplyId == null) {
      _showMessage('No hay insumos disponibles', isError: true);
      return;
    }

    if (_selectedSupplyMovementDate == null) {
      _showMessage('La fecha es obligatoria', isError: true);
      return;
    }

    final movement = SupplyMovement(
      id: _editingSupplyMovement?.id ?? 0,
      supply: supplyId,
      date: _selectedSupplyMovementDate!,
      tipoMovimiento: _selectedSupplyMovementType,
      quantity: double.parse(
        _supplyMovementQuantityController.text.trim().replaceAll(',', '.'),
      ),
      description: _supplyMovementDescriptionController.text.trim(),
      creadoPorId: _editingSupplyMovement?.creadoPorId,
      creadoEn: _editingSupplyMovement?.creadoEn,
    );

    final success = _editingSupplyMovement == null
        ? await controller.createSupplyMovement(movement)
        : await controller.updateSupplyMovement(movement);
    if (!mounted) return;

    if (success) {
      _showMessage(
        _editingSupplyMovement == null
            ? 'Movimiento de insumo registrado correctamente'
            : 'Movimiento de insumo actualizado correctamente',
      );
      _clearSupplyMovementForm();
      return;
    }

    _showMessage(
      controller.errorMessage ?? 'No se pudo guardar el movimiento de insumo',
      isError: true,
    );
  }

  Future<void> _submitEquipment(InventoryController controller) async {
    if (!_equipmentFormKey.currentState!.validate()) return;

    final equipment = Equipment(
      id: _editingEquipment?.id ?? 0,
      nombre: _equipmentNameController.text.trim(),
      tipoEquipo: _equipmentTypeController.text.trim(),
      quantity: int.parse(_equipmentQuantityController.text.trim()),
      estado: _selectedEquipmentStatus,
      fechaCompra: _selectedEquipmentPurchaseDate,
      observation: _equipmentObservationController.text.trim(),
      creadoEn: _editingEquipment?.creadoEn,
      actualizadoEn: _editingEquipment?.actualizadoEn,
    );

    final success = _editingEquipment == null
        ? await controller.createEquipment(equipment)
        : await controller.updateEquipment(equipment);
    if (!mounted) return;

    if (success) {
      _showMessage(
        _editingEquipment == null
            ? 'Equipo registrado correctamente'
            : 'Equipo actualizado correctamente',
      );
      _clearEquipmentForm();
      return;
    }

    _showMessage(
      controller.errorMessage ?? 'No se pudo guardar el equipo',
      isError: true,
    );
  }

  void _startEditSupply(Supply supply) {
    setState(() {
      _editingSupply = supply;
      _supplyNameController.text = supply.nombre;
      _supplyCategoryController.text = supply.categoria;
      _supplyUnitController.text = supply.unit;
      _supplyCurrentStockController.text = supply.stockActual.toString();
      _supplyMinimumStockController.text = supply.stockMinimo.toString();
    });
  }

  void _startEditSupplyMovement(SupplyMovement movement) {
    setState(() {
      _editingSupplyMovement = movement;
      _selectedSupplyId = movement.supply;
      _selectedSupplyMovementDate = movement.date;
      _supplyMovementDateController.text = Formatters.date(movement.date);
      _selectedSupplyMovementType = movement.tipoMovimiento;
      _supplyMovementQuantityController.text = movement.quantity.toString();
      _supplyMovementDescriptionController.text = movement.description;
    });
  }

  void _startEditEquipment(Equipment equipment) {
    setState(() {
      _editingEquipment = equipment;
      _equipmentNameController.text = equipment.nombre;
      _equipmentTypeController.text = equipment.tipoEquipo;
      _equipmentQuantityController.text = equipment.quantity.toString();
      _selectedEquipmentStatus = equipment.estado;
      _selectedEquipmentPurchaseDate = equipment.fechaCompra;
      _equipmentPurchaseDateController.text = equipment.fechaCompra == null
          ? ''
          : Formatters.date(equipment.fechaCompra!);
      _equipmentObservationController.text = equipment.observation;
    });
  }

  Future<void> _deleteSupply(
    InventoryController controller,
    Supply supply,
  ) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Eliminar insumo',
      message: 'Deseas eliminar el insumo ${supply.nombre}?',
      confirmLabel: 'Eliminar',
    );
    if (!confirmed) return;

    final success = await controller.deleteSupply(supply.id);
    if (!mounted) return;
    if (success) {
      if (_editingSupply?.id == supply.id) _clearSupplyForm();
      _showMessage('Insumo eliminado correctamente');
      return;
    }

    _showMessage(
      controller.errorMessage ?? 'No se pudo eliminar el insumo',
      isError: true,
    );
  }

  Future<void> _deleteSupplyMovement(
    InventoryController controller,
    SupplyMovement movement,
  ) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Eliminar movimiento de insumo',
      message: 'Deseas eliminar este movimiento?',
      confirmLabel: 'Eliminar',
    );
    if (!confirmed) return;

    final success = await controller.deleteSupplyMovement(movement.id);
    if (!mounted) return;
    if (success) {
      if (_editingSupplyMovement?.id == movement.id) _clearSupplyMovementForm();
      _showMessage('Movimiento de insumo eliminado correctamente');
      return;
    }

    _showMessage(
      controller.errorMessage ?? 'No se pudo eliminar el movimiento de insumo',
      isError: true,
    );
  }

  Future<void> _deleteEquipment(
    InventoryController controller,
    Equipment equipment,
  ) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Eliminar equipo',
      message: 'Deseas eliminar el equipo ${equipment.nombre}?',
      confirmLabel: 'Eliminar',
    );
    if (!confirmed) return;

    final success = await controller.deleteEquipment(equipment.id);
    if (!mounted) return;
    if (success) {
      if (_editingEquipment?.id == equipment.id) _clearEquipmentForm();
      _showMessage('Equipo eliminado correctamente');
      return;
    }

    _showMessage(
      controller.errorMessage ?? 'No se pudo eliminar el equipo',
      isError: true,
    );
  }

  Future<void> _editEggPrice(
    InventoryController controller,
    EggInventory item,
  ) async {
    final inferredAutoPackage =
        (item.precioPorPaquete - (item.precioPorMaple * 10)).abs() < 0.01;
    final maplePriceController = TextEditingController(
      text: item.precioPorMaple.toStringAsFixed(2),
    );
    final packagePriceController = TextEditingController(
      text: inferredAutoPackage ? '' : item.precioPorPaquete.toStringAsFixed(2),
    );
    final descriptionController = TextEditingController(text: item.description);
    var activo = item.activo;
    var autoCalculatePackage = inferredAutoPackage;

    try {
      final result = await showDialog<Map<String, dynamic>>(
        context: context,
        builder: (context) {
          return StatefulBuilder(
            builder: (context, setLocalState) {
              return AlertDialog(
                title: Text('Precios de venta - ${_eggLabel(item.categoria)}'),
                content: SizedBox(
                  width: 420,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        controller: maplePriceController,
                        autofocus: true,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Precio por maple (Bs)',
                          prefixIcon: Icon(Icons.payments_rounded),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: packagePriceController,
                        enabled: !autoCalculatePackage,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: 'Precio por paquete (Bs)',
                          prefixIcon: const Icon(Icons.inventory_2_outlined),
                          helperText: autoCalculatePackage
                              ? 'Se calcula automaticamente: maple x 10.'
                              : 'Opcional. Si queda vacio, se usa maple x 10.',
                        ),
                      ),
                      const SizedBox(height: 4),
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        value: autoCalculatePackage,
                        title: const Text('Calcular paquete automaticamente'),
                        onChanged: (value) {
                          setLocalState(() {
                            autoCalculatePackage = value ?? false;
                            if (autoCalculatePackage) {
                              packagePriceController.clear();
                            }
                          });
                        },
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: descriptionController,
                        minLines: 2,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Descripcion comercial',
                          prefixIcon: Icon(Icons.description_outlined),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Categoria activa para venta'),
                        value: activo,
                        onChanged: (value) =>
                            setLocalState(() => activo = value),
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancelar'),
                  ),
                  FilledButton(
                    onPressed: () {
                      final maple = double.tryParse(
                        maplePriceController.text.trim().replaceAll(',', '.'),
                      );
                      final packageRaw = packagePriceController.text
                          .trim()
                          .replaceAll(',', '.');
                      final packagePrice = packageRaw.isEmpty
                          ? null
                          : double.tryParse(packageRaw);

                      if (maple == null || maple <= 0) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Ingresa un precio por maple valido mayor a 0',
                            ),
                            backgroundColor: AppTheme.danger,
                          ),
                        );
                        return;
                      }

                      if (!autoCalculatePackage &&
                          packagePrice != null &&
                          packagePrice <= 0) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'El precio por paquete debe ser mayor a 0',
                            ),
                            backgroundColor: AppTheme.danger,
                          ),
                        );
                        return;
                      }

                      Navigator.of(context).pop({
                        'precio_por_maple': maple,
                        'precio_por_paquete': autoCalculatePackage
                            ? null
                            : packagePrice,
                        'auto_calculate_package': autoCalculatePackage,
                        'activo': activo,
                        'descripcion': descriptionController.text.trim(),
                      });
                    },
                    child: const Text('Guardar'),
                  ),
                ],
              );
            },
          );
        },
      );

      if (!mounted || result == null) return;

      final success = await controller.updateEggInventoryPrice(
        inventoryId: item.id,
        precioPorMaple: (result['precio_por_maple'] as num).toDouble(),
        precioPorPaquete: (result['precio_por_paquete'] as num?)?.toDouble(),
        autoCalculatePackage:
            result['auto_calculate_package'] as bool? ?? false,
        activo: result['activo'] as bool?,
        description: result['descripcion']?.toString(),
      );
      if (!mounted) return;
      if (success) {
        _showMessage('Configuracion de venta actualizada correctamente');
        return;
      }
      _showMessage(
        controller.errorMessage ?? 'No se pudo actualizar la configuracion',
        isError: true,
      );
    } finally {
      maplePriceController.dispose();
      packagePriceController.dispose();
      descriptionController.dispose();
    }
  }

  Future<void> _pickEggDate() async {
    final initialDate = _selectedEggDate ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      locale: const Locale('es', 'BO'),
    );
    if (picked == null) return;

    setState(() {
      _selectedEggDate = picked;
      _eggDateController.text = Formatters.date(picked);
    });
  }

  Future<void> _pickSupplyMovementDate() async {
    final initialDate = _selectedSupplyMovementDate ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      locale: const Locale('es', 'BO'),
    );
    if (picked == null) return;

    setState(() {
      _selectedSupplyMovementDate = picked;
      _supplyMovementDateController.text = Formatters.date(picked);
    });
  }

  Future<void> _pickEquipmentPurchaseDate() async {
    final initialDate = _selectedEquipmentPurchaseDate ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      locale: const Locale('es', 'BO'),
    );
    if (picked == null) return;

    setState(() {
      _selectedEquipmentPurchaseDate = picked;
      _equipmentPurchaseDateController.text = Formatters.date(picked);
    });
  }

  void _setEggCategory(String? value) {
    if (value == null) return;
    setState(() => _selectedEggCategory = value);
  }

  void _setEggMovementType(String? value) {
    if (value == null) return;
    setState(() => _selectedEggMovementType = value);
  }

  void _setEggSource(String? value) {
    if (value == null) return;
    setState(() => _selectedEggSource = value);
  }

  void _setSupplyId(int? value) {
    setState(() => _selectedSupplyId = value);
  }

  void _setSupplyMovementType(String? value) {
    if (value == null) return;
    setState(() => _selectedSupplyMovementType = value);
  }

  void _setEquipmentStatus(String? value) {
    if (value == null) return;
    setState(() => _selectedEquipmentStatus = value);
  }

  void _clearEggMovementForm() {
    setState(() {
      _selectedEggDate = null;
      _selectedEggCategory = 'FIRST';
      _selectedEggMovementType = 'IN';
      _selectedEggSource = 'MANUAL';
      _eggDateController.clear();
      _eggQuantityController.clear();
      _eggDescriptionController.clear();
    });
  }

  void _clearSupplyForm() {
    setState(() {
      _editingSupply = null;
      _supplyNameController.clear();
      _supplyCategoryController.clear();
      _supplyUnitController.clear();
      _supplyCurrentStockController.clear();
      _supplyMinimumStockController.clear();
    });
  }

  void _clearSupplyMovementForm() {
    setState(() {
      _editingSupplyMovement = null;
      _selectedSupplyMovementDate = null;
      _selectedSupplyMovementType = 'IN';
      _supplyMovementDateController.clear();
      _supplyMovementQuantityController.clear();
      _supplyMovementDescriptionController.clear();
    });
  }

  void _clearEquipmentForm() {
    setState(() {
      _editingEquipment = null;
      _selectedEquipmentPurchaseDate = null;
      _selectedEquipmentStatus = 'AVAILABLE';
      _equipmentNameController.clear();
      _equipmentTypeController.clear();
      _equipmentQuantityController.clear();
      _equipmentPurchaseDateController.clear();
      _equipmentObservationController.clear();
    });
  }

  String _eggLabel(String value) => _eggCategoryLabels[value] ?? value;

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppTheme.danger : null,
      ),
    );
  }
}

class _InventorySummary extends StatelessWidget {
  const _InventorySummary({
    required this.eggCategories,
    required this.supplies,
    required this.equipment,
  });

  final int eggCategories;
  final int supplies;
  final int equipment;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        _SummaryCard(
          icon: Icons.egg_alt_rounded,
          label: 'Categorias huevo',
          value: eggCategories.toString(),
        ),
        _SummaryCard(
          icon: Icons.science_outlined,
          label: 'Insumos',
          value: supplies.toString(),
        ),
        _SummaryCard(
          icon: Icons.precision_manufacturing_rounded,
          label: 'Equipos',
          value: equipment.toString(),
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 170),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: AppTheme.surface,
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: AppTheme.primaryGreen),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: Theme.of(context).textTheme.bodyMedium),
              Text(value, style: Theme.of(context).textTheme.titleLarge),
            ],
          ),
        ],
      ),
    );
  }
}

class _LowStockAlerts extends StatelessWidget {
  const _LowStockAlerts({
    required this.lowEggItems,
    required this.lowSupplyItems,
    required this.categoriaHuevoLabel,
  });

  final List<EggInventory> lowEggItems;
  final List<Supply> lowSupplyItems;
  final String Function(String) categoriaHuevoLabel;

  @override
  Widget build(BuildContext context) {
    if (lowEggItems.isEmpty && lowSupplyItems.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.danger.withValues(alpha: 0.09),
        border: Border.all(color: AppTheme.danger.withValues(alpha: 0.24)),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.warning_amber_rounded, color: AppTheme.danger),
              const SizedBox(width: 8),
              Text(
                'Alertas de stock bajo',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (lowEggItems.isNotEmpty)
            Text(
              'Huevos: ${lowEggItems.map((item) => categoriaHuevoLabel(item.categoria)).join(', ')}',
            ),
          if (lowSupplyItems.isNotEmpty)
            Text(
              'Insumos: ${lowSupplyItems.map((item) => item.nombre).join(', ')}',
            ),
        ],
      ),
    );
  }
}

class _EggMovementForm extends StatelessWidget {
  const _EggMovementForm({
    required this.formKey,
    required this.dateController,
    required this.quantityController,
    required this.descriptionController,
    required this.selectedCategory,
    required this.selectedMovementType,
    required this.selectedSource,
    required this.isSaving,
    required this.categoryLabels,
    required this.movementTypeLabels,
    required this.sourceLabels,
    required this.onCategoryChanged,
    required this.onMovementTypeChanged,
    required this.onSourceChanged,
    required this.onPickDate,
    required this.onSubmit,
    required this.onClear,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController dateController;
  final TextEditingController quantityController;
  final TextEditingController descriptionController;
  final String selectedCategory;
  final String selectedMovementType;
  final String selectedSource;
  final bool isSaving;
  final Map<String, String> categoryLabels;
  final Map<String, String> movementTypeLabels;
  final Map<String, String> sourceLabels;
  final ValueChanged<String?> onCategoryChanged;
  final ValueChanged<String?> onMovementTypeChanged;
  final ValueChanged<String?> onSourceChanged;
  final VoidCallback onPickDate;
  final VoidCallback onSubmit;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Registrar movimiento de huevos',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              CustomTextField(
                label: 'Fecha',
                controller: dateController,
                readOnly: true,
                prefixIcon: Icons.date_range_rounded,
                onTap: onPickDate,
                validator: (value) =>
                    Validators.required(value, fieldName: 'Fecha'),
              ),
              const SizedBox(height: 14),
              CustomDropdown<String>(
                key: ValueKey(selectedMovementType),
                label: 'Tipo de movimiento',
                value: selectedMovementType,
                items: movementTypeLabels.entries
                    .map(
                      (entry) => DropdownMenuItem<String>(
                        value: entry.key,
                        child: Text(entry.value),
                      ),
                    )
                    .toList(),
                onChanged: onMovementTypeChanged,
                validator: (value) =>
                    value == null ? 'Tipo es obligatorio' : null,
              ),
              const SizedBox(height: 14),
              CustomDropdown<String>(
                key: ValueKey(selectedCategory),
                label: 'Categoria',
                value: selectedCategory,
                items: AppConstants.eggCategories
                    .map(
                      (categoria) => DropdownMenuItem<String>(
                        value: categoria,
                        child: Text(categoryLabels[categoria] ?? categoria),
                      ),
                    )
                    .toList(),
                onChanged: onCategoryChanged,
                validator: (value) =>
                    value == null ? 'Categoria es obligatoria' : null,
              ),
              const SizedBox(height: 14),
              CustomDropdown<String>(
                key: ValueKey(selectedSource),
                label: 'Origen',
                value: selectedSource,
                items: sourceLabels.entries
                    .map(
                      (entry) => DropdownMenuItem<String>(
                        value: entry.key,
                        child: Text(entry.value),
                      ),
                    )
                    .toList(),
                onChanged: onSourceChanged,
                validator: (value) =>
                    value == null ? 'Origen es obligatorio' : null,
              ),
              const SizedBox(height: 14),
              CustomTextField(
                label: 'Cantidad',
                controller: quantityController,
                keyboardType: TextInputType.number,
                prefixIcon: Icons.pin_outlined,
                validator: (value) =>
                    Validators.positiveNumber(value, fieldName: 'Cantidad'),
              ),
              const SizedBox(height: 14),
              CustomTextField(
                label: 'Descripcion (opcional)',
                controller: descriptionController,
                prefixIcon: Icons.notes_rounded,
                maxLines: 2,
              ),
              const SizedBox(height: 20),
              CustomButton(
                label: 'Registrar',
                icon: Icons.add_rounded,
                onPressed: onSubmit,
                isLoading: isSaving,
                fullWidth: true,
              ),
              const SizedBox(height: 10),
              CustomButton(
                label: 'Limpiar',
                icon: Icons.cleaning_services_rounded,
                variant: CustomButtonVariant.secondary,
                onPressed: onClear,
                fullWidth: true,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EggInventoryPanel extends StatelessWidget {
  const _EggInventoryPanel({
    required this.inventory,
    required this.isLoading,
    required this.isSaving,
    required this.onEditPrice,
  });

  final List<EggInventory> inventory;
  final bool isLoading;
  final bool isSaving;
  final ValueChanged<EggInventory> onEditPrice;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _EggStockPanel(inventory: inventory, isLoading: isLoading),
        const SizedBox(height: 14),
        _EggPricesPanel(
          inventory: inventory,
          isLoading: isLoading,
          isSaving: isSaving,
          onEditPrice: onEditPrice,
        ),
      ],
    );
  }
}

class _EggStockPanel extends StatelessWidget {
  const _EggStockPanel({required this.inventory, required this.isLoading});

  final List<EggInventory> inventory;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.sizeOf(context).width >= 1080;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Stock de huevos',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 6),
            Text(
              'Disponibilidad real por categoria. Maples = floor(stock/30), paquetes = floor(stock/300).',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: AppTheme.textMuted),
            ),
            const SizedBox(height: 14),
            if (isLoading && inventory.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (inventory.isEmpty)
              const EmptyState(
                title: 'No hay stock de huevos',
                message: 'El inventario se mostrara cuando existan registros.',
                icon: Icons.egg_outlined,
              )
            else if (isDesktop)
              _EggStockTable(inventory: inventory)
            else
              _EggStockCards(inventory: inventory),
          ],
        ),
      ),
    );
  }
}

class _EggStockTable extends StatelessWidget {
  const _EggStockTable({required this.inventory});

  final List<EggInventory> inventory;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columns: const [
          DataColumn(label: Text('Categoria')),
          DataColumn(label: Text('Stock huevos')),
          DataColumn(label: Text('Maples')),
          DataColumn(label: Text('Paquetes')),
          DataColumn(label: Text('Estado')),
        ],
        rows: inventory.map((item) {
          return DataRow(
            cells: [
              DataCell(Text(item.categoriaHuevoLabel)),
              DataCell(Text(item.stockActual.toString())),
              DataCell(Text(item.availableMaples.toString())),
              DataCell(Text(item.availablePackages.toString())),
              DataCell(
                Text(
                  item.estadoLabel,
                  style: TextStyle(
                    color: _eggStatusColor(item.estadoLabel),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }
}

class _EggStockCards extends StatelessWidget {
  const _EggStockCards({required this.inventory});

  final List<EggInventory> inventory;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: inventory.map((item) {
        return Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.categoriaHuevoLabel,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text('Stock huevos: ${item.stockActual}'),
              Text('Maples disponibles: ${item.availableMaples}'),
              Text('Paquetes disponibles: ${item.availablePackages}'),
              const SizedBox(height: 4),
              Text(
                item.estadoLabel,
                style: TextStyle(
                  color: _eggStatusColor(item.estadoLabel),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class _EggPricesPanel extends StatelessWidget {
  const _EggPricesPanel({
    required this.inventory,
    required this.isLoading,
    required this.isSaving,
    required this.onEditPrice,
  });

  final List<EggInventory> inventory;
  final bool isLoading;
  final bool isSaving;
  final ValueChanged<EggInventory> onEditPrice;

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.sizeOf(context).width >= 1080;
    final categoriesCount = inventory.length;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.price_change_rounded, color: AppTheme.primaryGreen),
                const SizedBox(width: 8),
                Text(
                  'Poner precio por categoria',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.accentGreen.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.border),
              ),
              child: Text(
                'Configura precio por maple/paquete para las $categoriesCount categorias. Aqui se actualizan los precios que ve el cliente.',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Aqui el superusuario define el precio que vera el cliente en el catalogo publico.',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: AppTheme.textMuted),
            ),
            const SizedBox(height: 14),
            if (isLoading && inventory.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (inventory.isEmpty)
              const EmptyState(
                title: 'Sin categorias para precios',
                message:
                    'Registra stock para habilitar configuracion de precios.',
                icon: Icons.receipt_long_outlined,
              )
            else if (isDesktop)
              _EggPricesTable(
                inventory: inventory,
                isSaving: isSaving,
                onEditPrice: onEditPrice,
              )
            else
              _EggPricesCards(
                inventory: inventory,
                isSaving: isSaving,
                onEditPrice: onEditPrice,
              ),
          ],
        ),
      ),
    );
  }
}

class _EggPricesTable extends StatelessWidget {
  const _EggPricesTable({
    required this.inventory,
    required this.isSaving,
    required this.onEditPrice,
  });

  final List<EggInventory> inventory;
  final bool isSaving;
  final ValueChanged<EggInventory> onEditPrice;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columns: const [
          DataColumn(label: Text('Categoria')),
          DataColumn(label: Text('Precio maple')),
          DataColumn(label: Text('Precio paquete')),
          DataColumn(label: Text('Stock venta')),
          DataColumn(label: Text('Estado')),
          DataColumn(label: Text('Acciones')),
        ],
        rows: inventory.map((item) {
          return DataRow(
            cells: [
              DataCell(Text(item.categoriaHuevoLabel)),
              DataCell(
                Text('${Formatters.currency(item.precioPorMaple)} / maple'),
              ),
              DataCell(
                Text('${Formatters.currency(item.precioPorPaquete)} / paquete'),
              ),
              DataCell(
                Text(
                  '${item.availableMaples} maples / ${item.availablePackages} paquetes',
                ),
              ),
              DataCell(
                Text(
                  item.estadoLabel,
                  style: TextStyle(
                    color: _eggStatusColor(item.estadoLabel),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              DataCell(
                OutlinedButton.icon(
                  onPressed: isSaving ? null : () => onEditPrice(item),
                  icon: const Icon(Icons.edit_rounded, size: 18),
                  label: const Text('Editar precio'),
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }
}

class _EggPricesCards extends StatelessWidget {
  const _EggPricesCards({
    required this.inventory,
    required this.isSaving,
    required this.onEditPrice,
  });

  final List<EggInventory> inventory;
  final bool isSaving;
  final ValueChanged<EggInventory> onEditPrice;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: inventory.map((item) {
        return Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.categoriaHuevoLabel,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text('Precio maple: ${Formatters.currency(item.precioPorMaple)}'),
              Text(
                'Precio paquete: ${Formatters.currency(item.precioPorPaquete)}',
              ),
              Text(
                'Stock venta: ${item.availableMaples} maples / ${item.availablePackages} paquetes',
              ),
              if (item.description.trim().isNotEmpty)
                Text('Descripcion: ${item.description.trim()}'),
              const SizedBox(height: 4),
              Text(
                item.estadoLabel,
                style: TextStyle(
                  color: _eggStatusColor(item.estadoLabel),
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: FilledButton.icon(
                  onPressed: isSaving ? null : () => onEditPrice(item),
                  icon: const Icon(Icons.price_change_rounded),
                  label: const Text('Editar precio'),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

Color _eggStatusColor(String estadoLabel) {
  return switch (estadoLabel.trim().toLowerCase()) {
    'disponible' => AppTheme.primaryGreen,
    'poco stock' => AppTheme.warmBrown,
    'inactivo' => AppTheme.textMuted,
    _ => AppTheme.danger,
  };
}

class _EggMovementsPanel extends StatelessWidget {
  const _EggMovementsPanel({
    required this.movements,
    required this.searchController,
    required this.isLoading,
    required this.categoriaHuevoLabel,
    required this.movementTypeLabels,
    required this.sourceLabels,
  });

  final List<EggMovement> movements;
  final TextEditingController searchController;
  final bool isLoading;
  final String Function(String) categoriaHuevoLabel;
  final Map<String, String> movementTypeLabels;
  final Map<String, String> sourceLabels;

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.sizeOf(context).width >= 1080;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Movimientos de huevos',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 14),
            CustomTextField(
              label: 'Buscar por categoria, tipo, origen o descripcion',
              controller: searchController,
              prefixIcon: Icons.search_rounded,
            ),
            const SizedBox(height: 10),
            const _InlineInfo(
              icon: Icons.info_outline_rounded,
              message:
                  'Los movimientos de huevos permiten registro y consulta; edicion/eliminacion no estan habilitadas en backend.',
            ),
            const SizedBox(height: 14),
            if (isLoading && movements.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (movements.isEmpty)
              const EmptyState(
                title: 'No hay movimientos de huevos',
                message: 'Registra un movimiento para comenzar.',
                icon: Icons.compare_arrows_rounded,
              )
            else if (isDesktop)
              _EggMovementsTable(
                movements: movements,
                categoriaHuevoLabel: categoriaHuevoLabel,
                movementTypeLabels: movementTypeLabels,
                sourceLabels: sourceLabels,
              )
            else
              _EggMovementsCards(
                movements: movements,
                categoriaHuevoLabel: categoriaHuevoLabel,
                movementTypeLabels: movementTypeLabels,
                sourceLabels: sourceLabels,
              ),
          ],
        ),
      ),
    );
  }
}

class _EggMovementsTable extends StatelessWidget {
  const _EggMovementsTable({
    required this.movements,
    required this.categoriaHuevoLabel,
    required this.movementTypeLabels,
    required this.sourceLabels,
  });

  final List<EggMovement> movements;
  final String Function(String) categoriaHuevoLabel;
  final Map<String, String> movementTypeLabels;
  final Map<String, String> sourceLabels;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columns: const [
          DataColumn(label: Text('Fecha')),
          DataColumn(label: Text('Tipo')),
          DataColumn(label: Text('Categoria')),
          DataColumn(label: Text('Cantidad')),
          DataColumn(label: Text('Origen')),
          DataColumn(label: Text('Descripcion')),
        ],
        rows: movements.map((item) {
          return DataRow(
            cells: [
              DataCell(Text(Formatters.date(item.date))),
              DataCell(
                Text(
                  movementTypeLabels[item.tipoMovimiento] ?? item.tipoMovimiento,
                ),
              ),
              DataCell(Text(categoriaHuevoLabel(item.categoria))),
              DataCell(Text(item.quantity.toString())),
              DataCell(Text(sourceLabels[item.origen] ?? item.origen)),
              DataCell(Text(item.description.isEmpty ? '-' : item.description)),
            ],
          );
        }).toList(),
      ),
    );
  }
}

class _EggMovementsCards extends StatelessWidget {
  const _EggMovementsCards({
    required this.movements,
    required this.categoriaHuevoLabel,
    required this.movementTypeLabels,
    required this.sourceLabels,
  });

  final List<EggMovement> movements;
  final String Function(String) categoriaHuevoLabel;
  final Map<String, String> movementTypeLabels;
  final Map<String, String> sourceLabels;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: movements.map((item) {
        return Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${movementTypeLabels[item.tipoMovimiento] ?? item.tipoMovimiento} - ${categoriaHuevoLabel(item.categoria)}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text('Fecha: ${Formatters.date(item.date)}'),
              Text('Cantidad: ${item.quantity}'),
              Text('Origen: ${sourceLabels[item.origen] ?? item.origen}'),
              if (item.description.isNotEmpty)
                Text('Descripcion: ${item.description}'),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class _SupplyForm extends StatelessWidget {
  const _SupplyForm({
    required this.formKey,
    required this.nameController,
    required this.categoryController,
    required this.unitController,
    required this.currentStockController,
    required this.minimumStockController,
    required this.editingSupply,
    required this.isSaving,
    required this.onSubmit,
    required this.onClear,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController nameController;
  final TextEditingController categoryController;
  final TextEditingController unitController;
  final TextEditingController currentStockController;
  final TextEditingController minimumStockController;
  final Supply? editingSupply;
  final bool isSaving;
  final VoidCallback onSubmit;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final isEditing = editingSupply != null;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                isEditing ? 'Editar insumo' : 'Registrar insumo',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              CustomTextField(
                label: 'Nombre',
                controller: nameController,
                prefixIcon: Icons.label_outline_rounded,
                validator: (value) =>
                    Validators.required(value, fieldName: 'Nombre'),
              ),
              const SizedBox(height: 14),
              CustomTextField(
                label: 'Categoria',
                controller: categoryController,
                prefixIcon: Icons.category_outlined,
                validator: (value) =>
                    Validators.required(value, fieldName: 'Categoria'),
              ),
              const SizedBox(height: 14),
              CustomTextField(
                label: 'Unidad',
                controller: unitController,
                prefixIcon: Icons.straighten_rounded,
                validator: (value) =>
                    Validators.required(value, fieldName: 'Unidad'),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: CustomTextField(
                      label: 'Stock actual',
                      controller: currentStockController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      prefixIcon: Icons.inventory_2_outlined,
                      validator: _nonNegativeDecimalValidator,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: CustomTextField(
                      label: 'Stock minimo',
                      controller: minimumStockController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      prefixIcon: Icons.warning_amber_rounded,
                      validator: _nonNegativeDecimalValidator,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              CustomButton(
                label: isEditing ? 'Editar' : 'Registrar',
                icon: isEditing ? Icons.save_rounded : Icons.add_rounded,
                onPressed: onSubmit,
                isLoading: isSaving,
                fullWidth: true,
              ),
              const SizedBox(height: 10),
              CustomButton(
                label: 'Limpiar',
                icon: Icons.cleaning_services_rounded,
                variant: CustomButtonVariant.secondary,
                onPressed: onClear,
                fullWidth: true,
              ),
            ],
          ),
        ),
      ),
    );
  }

  String? _nonNegativeDecimalValidator(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Este campo es obligatorio';
    }
    final parsed = double.tryParse(value.trim().replaceAll(',', '.'));
    if (parsed == null || parsed < 0) {
      return 'Debe ser 0 o mayor';
    }
    return null;
  }
}

class _SupplyMovementForm extends StatelessWidget {
  const _SupplyMovementForm({
    required this.formKey,
    required this.supplies,
    required this.dateController,
    required this.quantityController,
    required this.descriptionController,
    required this.selectedSupplyId,
    required this.selectedMovementType,
    required this.editingMovement,
    required this.isSaving,
    required this.movementTypeLabels,
    required this.onSupplyChanged,
    required this.onMovementTypeChanged,
    required this.onPickDate,
    required this.onSubmit,
    required this.onClear,
  });

  final GlobalKey<FormState> formKey;
  final List<Supply> supplies;
  final TextEditingController dateController;
  final TextEditingController quantityController;
  final TextEditingController descriptionController;
  final int? selectedSupplyId;
  final String selectedMovementType;
  final SupplyMovement? editingMovement;
  final bool isSaving;
  final Map<String, String> movementTypeLabels;
  final ValueChanged<int?> onSupplyChanged;
  final ValueChanged<String?> onMovementTypeChanged;
  final VoidCallback onPickDate;
  final VoidCallback onSubmit;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final isEditing = editingMovement != null;
    final hasSupplies = supplies.isNotEmpty;
    final hasSelectedSupply =
        selectedSupplyId != null &&
        supplies.any((item) => item.id == selectedSupplyId);
    final effectiveSupplyId = hasSelectedSupply
        ? selectedSupplyId
        : (hasSupplies ? supplies.first.id : null);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                isEditing
                    ? 'Editar movimiento de insumo'
                    : 'Registrar movimiento de insumo',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              if (!hasSupplies)
                const _InlineInfo(
                  icon: Icons.info_outline_rounded,
                  message:
                      'No hay insumos disponibles para registrar movimientos.',
                )
              else
                CustomDropdown<int>(
                  key: ValueKey(effectiveSupplyId),
                  label: 'Insumo',
                  value: effectiveSupplyId,
                  items: supplies
                      .map(
                        (supply) => DropdownMenuItem<int>(
                          value: supply.id,
                          child: Text(supply.nombre),
                        ),
                      )
                      .toList(),
                  onChanged: onSupplyChanged,
                  validator: (value) =>
                      value == null ? 'Insumo es obligatorio' : null,
                ),
              const SizedBox(height: 14),
              CustomTextField(
                label: 'Fecha',
                controller: dateController,
                readOnly: true,
                prefixIcon: Icons.date_range_rounded,
                onTap: onPickDate,
                validator: (value) =>
                    Validators.required(value, fieldName: 'Fecha'),
              ),
              const SizedBox(height: 14),
              CustomDropdown<String>(
                key: ValueKey(selectedMovementType),
                label: 'Tipo de movimiento',
                value: selectedMovementType,
                items: movementTypeLabels.entries
                    .map(
                      (entry) => DropdownMenuItem<String>(
                        value: entry.key,
                        child: Text(entry.value),
                      ),
                    )
                    .toList(),
                onChanged: onMovementTypeChanged,
                validator: (value) =>
                    value == null ? 'Tipo es obligatorio' : null,
              ),
              const SizedBox(height: 14),
              CustomTextField(
                label: 'Cantidad',
                controller: quantityController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                prefixIcon: Icons.pin_outlined,
                validator: _positiveDecimalValidator,
              ),
              const SizedBox(height: 14),
              CustomTextField(
                label: 'Descripcion (opcional)',
                controller: descriptionController,
                prefixIcon: Icons.notes_rounded,
                maxLines: 2,
              ),
              const SizedBox(height: 20),
              CustomButton(
                label: isEditing ? 'Editar' : 'Registrar',
                icon: isEditing ? Icons.save_rounded : Icons.add_rounded,
                onPressed: hasSupplies ? onSubmit : null,
                isLoading: isSaving,
                fullWidth: true,
              ),
              const SizedBox(height: 10),
              CustomButton(
                label: 'Limpiar',
                icon: Icons.cleaning_services_rounded,
                variant: CustomButtonVariant.secondary,
                onPressed: onClear,
                fullWidth: true,
              ),
            ],
          ),
        ),
      ),
    );
  }

  String? _positiveDecimalValidator(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Cantidad es obligatoria';
    }
    final parsed = double.tryParse(value.trim().replaceAll(',', '.'));
    if (parsed == null || parsed <= 0) {
      return 'Cantidad debe ser mayor a 0';
    }
    return null;
  }
}

class _SuppliesPanel extends StatelessWidget {
  const _SuppliesPanel({
    required this.supplies,
    required this.searchController,
    required this.isLoading,
    required this.onRefresh,
    required this.onEdit,
    required this.onDelete,
  });

  final List<Supply> supplies;
  final TextEditingController searchController;
  final bool isLoading;
  final VoidCallback onRefresh;
  final ValueChanged<Supply> onEdit;
  final ValueChanged<Supply> onDelete;

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.sizeOf(context).width >= 1120;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Insumos',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  onPressed: isLoading ? null : onRefresh,
                  tooltip: 'Recargar',
                  icon: const Icon(Icons.refresh_rounded),
                ),
                if (isLoading)
                  const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            CustomTextField(
              label: 'Buscar por nombre, categoria o unidad',
              controller: searchController,
              prefixIcon: Icons.search_rounded,
            ),
            const SizedBox(height: 14),
            if (isLoading && supplies.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (supplies.isEmpty)
              const EmptyState(
                title: 'No hay insumos para mostrar',
                message: 'Registra un insumo para comenzar.',
                icon: Icons.science_outlined,
              )
            else if (isDesktop)
              _SuppliesTable(
                supplies: supplies,
                onEdit: onEdit,
                onDelete: onDelete,
              )
            else
              _SuppliesCards(
                supplies: supplies,
                onEdit: onEdit,
                onDelete: onDelete,
              ),
          ],
        ),
      ),
    );
  }
}

class _SuppliesTable extends StatelessWidget {
  const _SuppliesTable({
    required this.supplies,
    required this.onEdit,
    required this.onDelete,
  });

  final List<Supply> supplies;
  final ValueChanged<Supply> onEdit;
  final ValueChanged<Supply> onDelete;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columns: const [
          DataColumn(label: Text('Nombre')),
          DataColumn(label: Text('Categoria')),
          DataColumn(label: Text('Unidad')),
          DataColumn(label: Text('Stock actual')),
          DataColumn(label: Text('Stock minimo')),
          DataColumn(label: Text('Estado')),
          DataColumn(label: Text('Acciones')),
        ],
        rows: supplies.map((supply) {
          return DataRow(
            cells: [
              DataCell(Text(supply.nombre)),
              DataCell(Text(supply.categoria)),
              DataCell(Text(supply.unit)),
              DataCell(Text(supply.stockActual.toString())),
              DataCell(Text(supply.stockMinimo.toString())),
              DataCell(
                Text(
                  supply.stockBajo ? 'Stock bajo' : 'Normal',
                  style: TextStyle(
                    color: supply.stockBajo
                        ? AppTheme.danger
                        : AppTheme.warmBrown,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              DataCell(
                Wrap(
                  spacing: 8,
                  children: [
                    IconButton(
                      tooltip: 'Editar',
                      icon: const Icon(Icons.edit_rounded),
                      onPressed: () => onEdit(supply),
                    ),
                    IconButton(
                      tooltip: 'Eliminar',
                      icon: const Icon(Icons.delete_outline_rounded),
                      color: AppTheme.danger,
                      onPressed: () => onDelete(supply),
                    ),
                  ],
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }
}

class _SuppliesCards extends StatelessWidget {
  const _SuppliesCards({
    required this.supplies,
    required this.onEdit,
    required this.onDelete,
  });

  final List<Supply> supplies;
  final ValueChanged<Supply> onEdit;
  final ValueChanged<Supply> onDelete;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: supplies.map((supply) {
        return Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(supply.nombre, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 6),
              Text('Categoria: ${supply.categoria}'),
              Text('Unidad: ${supply.unit}'),
              Text('Stock: ${supply.stockActual}/${supply.stockMinimo}'),
              Text(
                supply.stockBajo ? 'Stock bajo' : 'Estado normal',
                style: TextStyle(
                  color: supply.stockBajo
                      ? AppTheme.danger
                      : AppTheme.warmBrown,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  CustomButton(
                    label: 'Editar',
                    icon: Icons.edit_rounded,
                    variant: CustomButtonVariant.secondary,
                    onPressed: () => onEdit(supply),
                  ),
                  CustomButton(
                    label: 'Eliminar',
                    icon: Icons.delete_outline_rounded,
                    variant: CustomButtonVariant.danger,
                    onPressed: () => onDelete(supply),
                  ),
                ],
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class _SupplyMovementsPanel extends StatelessWidget {
  const _SupplyMovementsPanel({
    required this.movements,
    required this.supplies,
    required this.searchController,
    required this.isLoading,
    required this.movementTypeLabels,
    required this.onEdit,
    required this.onDelete,
  });

  final List<SupplyMovement> movements;
  final List<Supply> supplies;
  final TextEditingController searchController;
  final bool isLoading;
  final Map<String, String> movementTypeLabels;
  final ValueChanged<SupplyMovement> onEdit;
  final ValueChanged<SupplyMovement> onDelete;

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.sizeOf(context).width >= 1120;
    final supplyLookup = {
      for (final supply in supplies) supply.id: supply.nombre,
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Movimientos de insumos',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 14),
            CustomTextField(
              label: 'Buscar por insumo, tipo o descripcion',
              controller: searchController,
              prefixIcon: Icons.search_rounded,
            ),
            const SizedBox(height: 14),
            if (isLoading && movements.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (movements.isEmpty)
              const EmptyState(
                title: 'No hay movimientos de insumos',
                message: 'Registra un movimiento para comenzar.',
                icon: Icons.swap_vert_rounded,
              )
            else if (isDesktop)
              _SupplyMovementsTable(
                movements: movements,
                supplyLookup: supplyLookup,
                movementTypeLabels: movementTypeLabels,
                onEdit: onEdit,
                onDelete: onDelete,
              )
            else
              _SupplyMovementsCards(
                movements: movements,
                supplyLookup: supplyLookup,
                movementTypeLabels: movementTypeLabels,
                onEdit: onEdit,
                onDelete: onDelete,
              ),
          ],
        ),
      ),
    );
  }
}

class _SupplyMovementsTable extends StatelessWidget {
  const _SupplyMovementsTable({
    required this.movements,
    required this.supplyLookup,
    required this.movementTypeLabels,
    required this.onEdit,
    required this.onDelete,
  });

  final List<SupplyMovement> movements;
  final Map<int, String> supplyLookup;
  final Map<String, String> movementTypeLabels;
  final ValueChanged<SupplyMovement> onEdit;
  final ValueChanged<SupplyMovement> onDelete;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columns: const [
          DataColumn(label: Text('Fecha')),
          DataColumn(label: Text('Insumo')),
          DataColumn(label: Text('Tipo')),
          DataColumn(label: Text('Cantidad')),
          DataColumn(label: Text('Descripcion')),
          DataColumn(label: Text('Acciones')),
        ],
        rows: movements.map((movement) {
          final supplyName =
              supplyLookup[movement.supply] ?? '#${movement.supply}';
          return DataRow(
            cells: [
              DataCell(Text(Formatters.date(movement.date))),
              DataCell(Text(supplyName)),
              DataCell(
                Text(
                  movementTypeLabels[movement.tipoMovimiento] ??
                      movement.tipoMovimiento,
                ),
              ),
              DataCell(Text(movement.quantity.toString())),
              DataCell(
                Text(movement.description.isEmpty ? '-' : movement.description),
              ),
              DataCell(
                Wrap(
                  spacing: 8,
                  children: [
                    IconButton(
                      tooltip: 'Editar',
                      icon: const Icon(Icons.edit_rounded),
                      onPressed: () => onEdit(movement),
                    ),
                    IconButton(
                      tooltip: 'Eliminar',
                      icon: const Icon(Icons.delete_outline_rounded),
                      color: AppTheme.danger,
                      onPressed: () => onDelete(movement),
                    ),
                  ],
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }
}

class _SupplyMovementsCards extends StatelessWidget {
  const _SupplyMovementsCards({
    required this.movements,
    required this.supplyLookup,
    required this.movementTypeLabels,
    required this.onEdit,
    required this.onDelete,
  });

  final List<SupplyMovement> movements;
  final Map<int, String> supplyLookup;
  final Map<String, String> movementTypeLabels;
  final ValueChanged<SupplyMovement> onEdit;
  final ValueChanged<SupplyMovement> onDelete;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: movements.map((movement) {
        final supplyName =
            supplyLookup[movement.supply] ?? '#${movement.supply}';
        return Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(supplyName, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 6),
              Text('Fecha: ${Formatters.date(movement.date)}'),
              Text(
                'Tipo: ${movementTypeLabels[movement.tipoMovimiento] ?? movement.tipoMovimiento}',
              ),
              Text('Cantidad: ${movement.quantity}'),
              if (movement.description.isNotEmpty)
                Text('Descripcion: ${movement.description}'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  CustomButton(
                    label: 'Editar',
                    icon: Icons.edit_rounded,
                    variant: CustomButtonVariant.secondary,
                    onPressed: () => onEdit(movement),
                  ),
                  CustomButton(
                    label: 'Eliminar',
                    icon: Icons.delete_outline_rounded,
                    variant: CustomButtonVariant.danger,
                    onPressed: () => onDelete(movement),
                  ),
                ],
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class _EquipmentForm extends StatelessWidget {
  const _EquipmentForm({
    required this.formKey,
    required this.nameController,
    required this.typeController,
    required this.quantityController,
    required this.purchaseDateController,
    required this.observationController,
    required this.selectedStatus,
    required this.editingEquipment,
    required this.statusLabels,
    required this.isSaving,
    required this.onStatusChanged,
    required this.onPickPurchaseDate,
    required this.onSubmit,
    required this.onClear,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController nameController;
  final TextEditingController typeController;
  final TextEditingController quantityController;
  final TextEditingController purchaseDateController;
  final TextEditingController observationController;
  final String selectedStatus;
  final Equipment? editingEquipment;
  final Map<String, String> statusLabels;
  final bool isSaving;
  final ValueChanged<String?> onStatusChanged;
  final VoidCallback onPickPurchaseDate;
  final VoidCallback onSubmit;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final isEditing = editingEquipment != null;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                isEditing ? 'Editar equipo' : 'Registrar equipo',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              CustomTextField(
                label: 'Nombre',
                controller: nameController,
                prefixIcon: Icons.precision_manufacturing_rounded,
                validator: (value) =>
                    Validators.required(value, fieldName: 'Nombre'),
              ),
              const SizedBox(height: 14),
              CustomTextField(
                label: 'Tipo de equipo',
                controller: typeController,
                prefixIcon: Icons.category_outlined,
                validator: (value) =>
                    Validators.required(value, fieldName: 'Tipo de equipo'),
              ),
              const SizedBox(height: 14),
              CustomTextField(
                label: 'Cantidad',
                controller: quantityController,
                keyboardType: TextInputType.number,
                prefixIcon: Icons.pin_outlined,
                validator: _quantityValidator,
              ),
              const SizedBox(height: 14),
              CustomDropdown<String>(
                key: ValueKey(selectedStatus),
                label: 'Estado',
                value: selectedStatus,
                items: statusLabels.entries
                    .map(
                      (entry) => DropdownMenuItem<String>(
                        value: entry.key,
                        child: Text(entry.value),
                      ),
                    )
                    .toList(),
                onChanged: onStatusChanged,
                validator: (value) =>
                    value == null ? 'Estado es obligatorio' : null,
              ),
              const SizedBox(height: 14),
              CustomTextField(
                label: 'Fecha de compra (opcional)',
                controller: purchaseDateController,
                readOnly: true,
                prefixIcon: Icons.event_available_rounded,
                onTap: onPickPurchaseDate,
              ),
              const SizedBox(height: 14),
              CustomTextField(
                label: 'Observacion',
                controller: observationController,
                prefixIcon: Icons.notes_rounded,
                maxLines: 2,
              ),
              const SizedBox(height: 20),
              CustomButton(
                label: isEditing ? 'Editar' : 'Registrar',
                icon: isEditing ? Icons.save_rounded : Icons.add_rounded,
                onPressed: onSubmit,
                isLoading: isSaving,
                fullWidth: true,
              ),
              const SizedBox(height: 10),
              CustomButton(
                label: 'Limpiar',
                icon: Icons.cleaning_services_rounded,
                variant: CustomButtonVariant.secondary,
                onPressed: onClear,
                fullWidth: true,
              ),
            ],
          ),
        ),
      ),
    );
  }

  String? _quantityValidator(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Cantidad es obligatoria';
    }
    final parsed = int.tryParse(value.trim());
    if (parsed == null || parsed <= 0) {
      return 'Cantidad debe ser mayor a 0';
    }
    return null;
  }
}

class _EquipmentPanel extends StatelessWidget {
  const _EquipmentPanel({
    required this.equipment,
    required this.searchController,
    required this.statusLabels,
    required this.isLoading,
    required this.onRefresh,
    required this.onEdit,
    required this.onDelete,
  });

  final List<Equipment> equipment;
  final TextEditingController searchController;
  final Map<String, String> statusLabels;
  final bool isLoading;
  final VoidCallback onRefresh;
  final ValueChanged<Equipment> onEdit;
  final ValueChanged<Equipment> onDelete;

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.sizeOf(context).width >= 1080;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Equipos',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  onPressed: isLoading ? null : onRefresh,
                  tooltip: 'Recargar',
                  icon: const Icon(Icons.refresh_rounded),
                ),
                if (isLoading)
                  const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            CustomTextField(
              label: 'Buscar por nombre, tipo, estado u observacion',
              controller: searchController,
              prefixIcon: Icons.search_rounded,
            ),
            const SizedBox(height: 14),
            if (isLoading && equipment.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (equipment.isEmpty)
              const EmptyState(
                title: 'No hay equipos para mostrar',
                message: 'Registra un equipo para comenzar.',
                icon: Icons.precision_manufacturing_rounded,
              )
            else if (isDesktop)
              _EquipmentTable(
                equipment: equipment,
                statusLabels: statusLabels,
                onEdit: onEdit,
                onDelete: onDelete,
              )
            else
              _EquipmentCards(
                equipment: equipment,
                statusLabels: statusLabels,
                onEdit: onEdit,
                onDelete: onDelete,
              ),
          ],
        ),
      ),
    );
  }
}

class _EquipmentTable extends StatelessWidget {
  const _EquipmentTable({
    required this.equipment,
    required this.statusLabels,
    required this.onEdit,
    required this.onDelete,
  });

  final List<Equipment> equipment;
  final Map<String, String> statusLabels;
  final ValueChanged<Equipment> onEdit;
  final ValueChanged<Equipment> onDelete;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columns: const [
          DataColumn(label: Text('Nombre')),
          DataColumn(label: Text('Tipo')),
          DataColumn(label: Text('Cantidad')),
          DataColumn(label: Text('Estado')),
          DataColumn(label: Text('Compra')),
          DataColumn(label: Text('Acciones')),
        ],
        rows: equipment.map((item) {
          return DataRow(
            cells: [
              DataCell(Text(item.nombre)),
              DataCell(Text(item.tipoEquipo)),
              DataCell(Text(item.quantity.toString())),
              DataCell(Text(statusLabels[item.estado] ?? item.estado)),
              DataCell(
                Text(
                  item.fechaCompra == null
                      ? '-'
                      : Formatters.date(item.fechaCompra!),
                ),
              ),
              DataCell(
                Wrap(
                  spacing: 8,
                  children: [
                    IconButton(
                      tooltip: 'Editar',
                      icon: const Icon(Icons.edit_rounded),
                      onPressed: () => onEdit(item),
                    ),
                    IconButton(
                      tooltip: 'Eliminar',
                      icon: const Icon(Icons.delete_outline_rounded),
                      color: AppTheme.danger,
                      onPressed: () => onDelete(item),
                    ),
                  ],
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }
}

class _EquipmentCards extends StatelessWidget {
  const _EquipmentCards({
    required this.equipment,
    required this.statusLabels,
    required this.onEdit,
    required this.onDelete,
  });

  final List<Equipment> equipment;
  final Map<String, String> statusLabels;
  final ValueChanged<Equipment> onEdit;
  final ValueChanged<Equipment> onDelete;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: equipment.map((item) {
        return Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(item.nombre, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 6),
              Text('Tipo: ${item.tipoEquipo}'),
              Text('Cantidad: ${item.quantity}'),
              Text('Estado: ${statusLabels[item.estado] ?? item.estado}'),
              if (item.fechaCompra != null)
                Text('Compra: ${Formatters.date(item.fechaCompra!)}'),
              if (item.observation.isNotEmpty) Text('Obs: ${item.observation}'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  CustomButton(
                    label: 'Editar',
                    icon: Icons.edit_rounded,
                    variant: CustomButtonVariant.secondary,
                    onPressed: () => onEdit(item),
                  ),
                  CustomButton(
                    label: 'Eliminar',
                    icon: Icons.delete_outline_rounded,
                    variant: CustomButtonVariant.danger,
                    onPressed: () => onDelete(item),
                  ),
                ],
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class _InlineInfo extends StatelessWidget {
  const _InlineInfo({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.softYellow.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppTheme.warmBrown),
          const SizedBox(width: 8),
          Expanded(child: Text(message)),
        ],
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({
    required this.message,
    required this.onRetry,
    required this.onClose,
  });

  final String message;
  final VoidCallback onRetry;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.danger.withValues(alpha: 0.1),
        border: Border.all(color: AppTheme.danger.withValues(alpha: 0.25)),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, color: AppTheme.danger),
          const SizedBox(width: 12),
          Expanded(child: Text(message)),
          TextButton(onPressed: onRetry, child: const Text('Reintentar')),
          IconButton(
            onPressed: onClose,
            icon: const Icon(Icons.close_rounded),
            tooltip: 'Cerrar',
          ),
        ],
      ),
    );
  }
}

