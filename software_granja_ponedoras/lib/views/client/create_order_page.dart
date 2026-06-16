import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../controllers/orders_controller.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/api_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/google_maps_web_loader.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/custom_button.dart';
import '../../core/widgets/custom_dropdown.dart';
import '../../core/widgets/custom_text_field.dart';
import '../../core/widgets/delivery_time_selector.dart';
import '../../models/egg_inventory.dart';
import '../../models/order.dart';
import '../../services/api/inventory_api_service.dart';

class CreateOrderPage extends StatefulWidget {
  const CreateOrderPage({super.key});

  @override
  State<CreateOrderPage> createState() => _CreateOrderPageState();
}

class _CreateOrderPageState extends State<CreateOrderPage> {
  static const LatLng _defaultMapCenter = LatLng(-17.7833, -63.1821);

  final _formKey = GlobalKey<FormState>();
  final _quantityController = TextEditingController();
  final _addressController = TextEditingController();
  final _referenceController = TextEditingController();
  final _observationController = TextEditingController();
  final _dateController = TextEditingController();
  final _timeController = TextEditingController();
  final _latitudeController = TextEditingController();
  final _longitudeController = TextEditingController();

  String _selectedCategory = AppConstants.eggCategories.first;
  String _selectedPaymentMethod = AppConstants.paymentMethods.first;
  DateTime? _deliveryDate;
  TimeOfDay? _deliveryTime;
  bool _useCoordinates = false;
  bool _showMapSelector = false;
  bool _isMapLoading = false;
  bool _mapLoadFailed = false;
  LatLng? _selectedMapLocation;
  GoogleMapController? _mapController;
  Timer? _mapLoadTimer;
  List<EggInventory> _catalog = const [];

  @override
  void initState() {
    super.initState();
    _quantityController.addListener(() => setState(() {}));
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _loadCatalog();
      if (!mounted) return;
      final controller = context.read<OrdersController>();
      if (controller.orders.isEmpty) {
        await controller.loadOrders();
      }
      if (!mounted) return;
      _prefillFromRecentOrder(controller.orders);
    });
  }

  @override
  void dispose() {
    _mapController?.dispose();
    _cancelMapLoadTimer();
    _quantityController.dispose();
    _addressController.dispose();
    _referenceController.dispose();
    _observationController.dispose();
    _dateController.dispose();
    _timeController.dispose();
    _latitudeController.dispose();
    _longitudeController.dispose();
    super.dispose();
  }

  Future<void> _loadCatalog() async {
    try {
      final catalog = await context
          .read<InventoryApiService>()
          .getEggInventory();
      if (!mounted) return;
      final sorted = [...catalog]
        ..sort((a, b) => a.categoria.compareTo(b.categoria));
      setState(() {
        _catalog = sorted;
        if (_catalog.isNotEmpty &&
            !_catalog.any((item) => item.categoria == _selectedCategory)) {
          _selectedCategory = _catalog.first.categoria;
        }
      });
    } catch (_) {
      // Si falla el catálogo, se conserva fallback local.
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _deliveryDate ?? now.add(const Duration(days: 1)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 90)),
      locale: const Locale('es', 'BO'),
    );
    if (picked == null) return;
    setState(() {
      _deliveryDate = picked;
      _dateController.text = DateFormat('dd/MM/yyyy').format(picked);
    });
  }

  Future<void> _pickTime() async {
    final picked = await showDeliveryTimeSelector(
      context: context,
      initialTime: _deliveryTime,
    );
    if (picked == null) return;
    setState(() {
      _deliveryTime = picked;
      _timeController.text = formatDeliveryTime(picked);
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_deliveryDate == null || _deliveryTime == null) {
      _showMessage('Fecha y hora de entrega son obligatorias', isError: true);
      return;
    }

    final latitude = _parseCoordinate(_latitudeController.text.trim());
    final longitude = _parseCoordinate(_longitudeController.text.trim());
    if (_useCoordinates) {
      if (latitude == null || longitude == null) {
        _showMessage(
          'Si activas coordenadas manuales, debes completar latitud y longitud',
          isError: true,
        );
        return;
      }
    }

    final order = await context.read<OrdersController>().createClientOrder(
      categoriaHuevo: _selectedCategory,
      quantity: int.parse(_quantityController.text.trim()),
      precioUnitario: _currentUnitPrice(context),
      deliveryAddress: _addressController.text.trim(),
      deliveryReference: _referenceController.text.trim(),
      fechaEntrega: DateFormat('yyyy-MM-dd').format(_deliveryDate!),
      horaEntrega:
          '${_deliveryTime!.hour.toString().padLeft(2, '0')}:${_deliveryTime!.minute.toString().padLeft(2, '0')}:00',
      metodoPago: _selectedPaymentMethod,
      latitude: _useCoordinates ? latitude : null,
      longitude: _useCoordinates ? longitude : null,
      observation: _observationController.text.trim(),
    );

    if (!mounted) return;

    if (order == null) {
      final error = context.read<OrdersController>().errorMessage;
      _showMessage(error ?? 'No se pudo registrar el pedido', isError: true);
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          icon: const Icon(
            Icons.check_circle_rounded,
            color: AppTheme.primaryGreen,
            size: 36,
          ),
          title: const Text('Pedido registrado'),
          content: const Text(
            'Tu pedido fue registrado. Espera confirmación del administrador.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Entendido'),
            ),
          ],
        );
      },
    );

    if (!mounted) return;
    context.go('/client/order-estado');
  }

  @override
  Widget build(BuildContext context) {
    final total = _estimateTotal(context);

    return AppShell(
      rol: AppConstants.roleClient,
      selectedPath: '/client/order',
      title: 'Nuevo pedido',
      child: Consumer<OrdersController>(
        builder: (context, ordersController, _) {
          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Registrar pedido',
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Completa los datos del pedido, la dirección de entrega y confirma.',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final isDesktop = constraints.maxWidth >= 1100;

                    final form = Card(
                      child: Padding(
                        padding: const EdgeInsets.all(22),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'Datos del pedido',
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              const SizedBox(height: 16),
                              Wrap(
                                spacing: 12,
                                runSpacing: 12,
                                children: [
                                  _FieldBox(
                                    isDesktop: isDesktop,
                                    child: CustomDropdown<String>(
                                      label: 'Categoria',
                                      value: _selectedCategory,
                                      items: _categoryOptions()
                                          .map(
                                            (
                                              categoria,
                                            ) => DropdownMenuItem<String>(
                                              value: categoria,
                                              child: Text(
                                                'Huevo ${_eggCategoryLabel(categoria)}',
                                              ),
                                            ),
                                          )
                                          .toList(),
                                      onChanged: (value) {
                                        if (value == null) return;
                                        setState(
                                          () => _selectedCategory = value,
                                        );
                                      },
                                    ),
                                  ),
                                  _FieldBox(
                                    isDesktop: isDesktop,
                                    child: CustomTextField(
                                      label: 'Cantidad',
                                      controller: _quantityController,
                                      hintText: 'Cuantos maples de huevo',
                                      keyboardType: TextInputType.number,
                                      prefixIcon: Icons.pin_outlined,
                                      validator: (value) =>
                                          Validators.positiveNumber(
                                            value,
                                            fieldName: 'Cantidad',
                                          ),
                                    ),
                                  ),
                                  _FieldBox(
                                    isDesktop: isDesktop,
                                    child: CustomDropdown<String>(
                                      label: 'Metodo de pago',
                                      value: _selectedPaymentMethod,
                                      items: AppConstants.paymentMethods
                                          .map(
                                            (method) =>
                                                DropdownMenuItem<String>(
                                                  value: method,
                                                  child: Text(
                                                    method == 'CASH'
                                                        ? 'Efectivo'
                                                        : 'QR',
                                                  ),
                                                ),
                                          )
                                          .toList(),
                                      onChanged: (value) {
                                        if (value == null) return;
                                        setState(
                                          () => _selectedPaymentMethod = value,
                                        );
                                      },
                                    ),
                                  ),
                                  _FieldBox(
                                    isDesktop: isDesktop,
                                    child: CustomTextField(
                                      label: 'Fecha de entrega',
                                      controller: _dateController,
                                      readOnly: true,
                                      prefixIcon: Icons.date_range_rounded,
                                      onTap: _pickDate,
                                      validator: (value) => Validators.required(
                                        value,
                                        fieldName: 'Fecha de entrega',
                                      ),
                                    ),
                                  ),
                                  _FieldBox(
                                    isDesktop: isDesktop,
                                    child: CustomTextField(
                                      label: 'Hora de entrega',
                                      controller: _timeController,
                                      readOnly: true,
                                      prefixIcon: Icons.schedule_rounded,
                                      onTap: _pickTime,
                                      validator: (value) => Validators.required(
                                        value,
                                        fieldName: 'Hora de entrega',
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 18),
                              Text(
                                'Ubicación de entrega',
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              const SizedBox(height: 14),
                              CustomTextField(
                                label: 'Dirección',
                                controller: _addressController,
                                prefixIcon: Icons.location_on_outlined,
                                validator: (value) => Validators.required(
                                  value,
                                  fieldName: 'Dirección',
                                ),
                              ),
                              const SizedBox(height: 12),
                              CustomTextField(
                                label: 'Referencia',
                                controller: _referenceController,
                                prefixIcon: Icons.signpost_outlined,
                              ),
                              const SizedBox(height: 12),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Text(
                                      _selectedMapLocation == null
                                          ? 'Puedes seleccionar el punto de entrega en el mapa o continuar solo con dirección manual.'
                                          : 'Ubicación seleccionada: ${_selectedMapLocation!.latitude.toStringAsFixed(6)}, ${_selectedMapLocation!.longitude.toStringAsFixed(6)}',
                                      style: Theme.of(
                                        context,
                                      ).textTheme.bodyMedium,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  OutlinedButton.icon(
                                    onPressed: _toggleMapSelector,
                                    icon: Icon(
                                      _showMapSelector
                                          ? Icons.layers_clear_rounded
                                          : Icons.map_outlined,
                                    ),
                                    label: Text(
                                      _showMapSelector
                                          ? 'Ocultar mapa'
                                          : 'Seleccionar en mapa',
                                    ),
                                  ),
                                ],
                              ),
                              if (_showMapSelector) ...[
                                const SizedBox(height: 10),
                                Container(
                                  height: 320,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: AppTheme.border),
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: _mapLoadFailed
                                      ? Container(
                                          color: AppTheme.surface,
                                          padding: const EdgeInsets.all(16),
                                          child: Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              const Icon(
                                                Icons.map_outlined,
                                                size: 36,
                                                color: AppTheme.danger,
                                              ),
                                              const SizedBox(height: 10),
                                              const Text(
                                                'No se pudo cargar el mapa. Verifica la API key de Google Maps o ingresa la direccion manualmente.',
                                                textAlign: TextAlign.center,
                                                style: TextStyle(
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                              const SizedBox(height: 12),
                                              OutlinedButton.icon(
                                                onPressed: _retryMapLoad,
                                                icon: const Icon(
                                                  Icons.refresh_rounded,
                                                ),
                                                label: const Text('Reintentar'),
                                              ),
                                            ],
                                          ),
                                        )
                                      : Stack(
                                          children: [
                                            GoogleMap(
                                              initialCameraPosition:
                                                  CameraPosition(
                                                    target:
                                                        _selectedMapLocation ??
                                                        _defaultMapCenter,
                                                    zoom: 13,
                                                  ),
                                              onMapCreated: _onMapCreated,
                                              onTap: _onMapTap,
                                              markers: {
                                                if (_selectedMapLocation !=
                                                    null)
                                                  Marker(
                                                    markerId: const MarkerId(
                                                      'delivery-point',
                                                    ),
                                                    position:
                                                        _selectedMapLocation!,
                                                  ),
                                              },
                                              myLocationButtonEnabled: false,
                                              zoomControlsEnabled: true,
                                              mapToolbarEnabled: false,
                                            ),
                                            if (_isMapLoading)
                                              Container(
                                                color: Colors.white.withValues(
                                                  alpha: 0.55,
                                                ),
                                                alignment: Alignment.center,
                                                child:
                                                    const CircularProgressIndicator(),
                                              ),
                                          ],
                                        ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Si el mapa no carga, registra dirección y referencia manualmente.',
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              ],
                              const SizedBox(height: 12),
                              SwitchListTile.adaptive(
                                value: _useCoordinates,
                                contentPadding: EdgeInsets.zero,
                                title: const Text(
                                  'Usar coordenadas en el pedido (opcional)',
                                ),
                                onChanged: (value) {
                                  setState(() => _useCoordinates = value);
                                },
                              ),
                              if (_useCoordinates) ...[
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Expanded(
                                      child: CustomTextField(
                                        label: 'Latitud',
                                        controller: _latitudeController,
                                        keyboardType:
                                            const TextInputType.numberWithOptions(
                                              decimal: true,
                                              signed: true,
                                            ),
                                        prefixIcon: Icons.my_location_rounded,
                                        validator: _coordinateValidator,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: CustomTextField(
                                        label: 'Longitud',
                                        controller: _longitudeController,
                                        keyboardType:
                                            const TextInputType.numberWithOptions(
                                              decimal: true,
                                              signed: true,
                                            ),
                                        prefixIcon:
                                            Icons.location_searching_rounded,
                                        validator: _coordinateValidator,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                              const SizedBox(height: 16),
                              CustomTextField(
                                label: 'Observacion (opcional)',
                                controller: _observationController,
                                prefixIcon: Icons.notes_rounded,
                                maxLines: 2,
                              ),
                            ],
                          ),
                        ),
                      ),
                    );

                    final summary = Card(
                      child: Padding(
                        padding: const EdgeInsets.all(22),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Resumen',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 12),
                            _SummaryLine(
                              label: 'Categoria',
                              value:
                                  'Huevo ${_eggCategoryLabel(_selectedCategory)}',
                            ),
                            _SummaryLine(
                              label: 'Cantidad',
                              value: _quantityController.text.trim().isEmpty
                                  ? '-'
                                  : _quantityController.text.trim(),
                            ),
                            _SummaryLine(
                              label: 'Precio unitario',
                              value: Formatters.currency(
                                _currentUnitPrice(context),
                              ),
                            ),
                            _SummaryLine(
                              label: 'Pago',
                              value: _selectedPaymentMethod == 'CASH'
                                  ? 'Efectivo'
                                  : 'QR',
                            ),
                            _SummaryLine(
                              label: 'Entrega',
                              value:
                                  '${_dateController.text.trim()} ${_timeController.text.trim()}',
                            ),
                            const SizedBox(height: 12),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: AppTheme.accentGreen.withValues(
                                  alpha: 0.12,
                                ),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Text(
                                'Total estimado: ${Formatters.currency(total)}',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                            const SizedBox(height: 16),
                            CustomButton(
                              label: 'Confirmar pedido',
                              icon: Icons.check_circle_rounded,
                              onPressed: _submit,
                              isLoading: ordersController.isLoading,
                              fullWidth: true,
                            ),
                            const SizedBox(height: 10),
                            CustomButton(
                              label: 'Ver mis pedidos',
                              icon: Icons.assignment_rounded,
                              variant: CustomButtonVariant.secondary,
                              onPressed: () =>
                                  context.go('/client/order-estado'),
                              fullWidth: true,
                            ),
                          ],
                        ),
                      ),
                    );

                    if (isDesktop) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 3, child: form),
                          const SizedBox(width: 16),
                          Expanded(flex: 2, child: summary),
                        ],
                      );
                    }

                    return Column(
                      children: [form, const SizedBox(height: 16), summary],
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  double _estimateTotal(BuildContext context) {
    final quantity = int.tryParse(_quantityController.text.trim()) ?? 0;
    final precioUnitario = _currentUnitPrice(context);
    return quantity * precioUnitario;
  }

  List<String> _categoryOptions() {
    if (_catalog.isEmpty) return AppConstants.eggCategories;
    return _catalog.map((item) => item.categoria).toList();
  }

  double _currentUnitPrice(BuildContext context) {
    for (final item in _catalog) {
      if (item.categoria == _selectedCategory) {
        return item.precioPublico;
      }
    }
    return context.read<OrdersController>().priceForCategory(_selectedCategory);
  }

  void _prefillFromRecentOrder(List<Order> orders) {
    if (_addressController.text.trim().isNotEmpty) return;
    for (final order in orders) {
      final location = order.ubicacionEntrega;
      if (location == null) continue;
      if (location.direccion.trim().isEmpty) continue;
      _addressController.text = location.direccion;
      _referenceController.text = location.reference;
      if (location.latitude != null && location.longitude != null) {
        _latitudeController.text = location.latitude!.toStringAsFixed(6);
        _longitudeController.text = location.longitude!.toStringAsFixed(6);
        _selectedMapLocation = LatLng(location.latitude!, location.longitude!);
      }
      break;
    }
  }

  void _toggleMapSelector() {
    final shouldOpen = !_showMapSelector;
    if (!shouldOpen) {
      setState(() {
        _showMapSelector = false;
        _isMapLoading = false;
        _mapLoadFailed = false;
      });
      _cancelMapLoadTimer();
      return;
    }

    _openMapSelector();
  }

  Future<void> _openMapSelector() async {
    final mapReady = await ensureGoogleMapsWebLoaded(
      apiKey: ApiConstants.googleMapsApiKey,
    );

    if (!mounted) return;

    setState(() {
      _showMapSelector = true;
    });

    if (!mapReady) {
      setState(() {
        _isMapLoading = false;
        _mapLoadFailed = true;
      });
      _showMessage(
        'Google Maps no esta configurado. Usa una API key valida en GOOGLE_MAPS_API_KEY.',
        isError: true,
      );
      return;
    }

    _startMapLoadTimer();
  }

  void _startMapLoadTimer() {
    _cancelMapLoadTimer();
    setState(() {
      _isMapLoading = true;
      _mapLoadFailed = false;
    });

    _mapLoadTimer = Timer(const Duration(seconds: 10), () {
      if (!mounted || !_isMapLoading) return;
      setState(() {
        _isMapLoading = false;
        _mapLoadFailed = true;
      });
      _showMessage(
        'No se pudo cargar el mapa. Verifica la API key de Google Maps o ingresa la direccion manualmente.',
        isError: true,
      );
    });
  }

  void _cancelMapLoadTimer() {
    _mapLoadTimer?.cancel();
    _mapLoadTimer = null;
  }

  void _retryMapLoad() {
    _startMapLoadTimer();
  }

  void _onMapCreated(GoogleMapController controller) {
    _mapController?.dispose();
    _mapController = controller;
    if (!mounted) return;
    _cancelMapLoadTimer();
    setState(() {
      _isMapLoading = false;
      _mapLoadFailed = false;
    });
  }

  void _onMapTap(LatLng position) {
    setState(() {
      _selectedMapLocation = position;
      _useCoordinates = true;
      _latitudeController.text = position.latitude.toStringAsFixed(6);
      _longitudeController.text = position.longitude.toStringAsFixed(6);
    });
  }

  String? _coordinateValidator(String? value) {
    if (!_useCoordinates) return null;
    if (value == null || value.trim().isEmpty) {
      return 'Campo obligatorio';
    }
    final parsed = _parseCoordinate(value.trim());
    if (parsed == null) return 'Coordenada inválida';
    return null;
  }

  double? _parseCoordinate(String raw) {
    if (raw.isEmpty) return null;
    return double.tryParse(raw.replaceAll(',', '.'));
  }

  String _eggCategoryLabel(String value) {
    return switch (value) {
      'FIRST' => 'Primera',
      'SECOND' => 'Segunda',
      'THIRD' => 'Tercera',
      'FOURTH' => 'Cuarta',
      'FIFTH' => 'Quinta',
      'CRACKED' => 'Picado',
      'STAINED' => 'Manchado',
      'EXTRA' => 'Extra',
      _ => value,
    };
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppTheme.danger : null,
      ),
    );
  }
}

class _FieldBox extends StatelessWidget {
  const _FieldBox({required this.isDesktop, required this.child});

  final bool isDesktop;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SizedBox(width: isDesktop ? 320 : double.infinity, child: child);
  }
}

class _SummaryLine extends StatelessWidget {
  const _SummaryLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          SizedBox(width: 90, child: Text('$label:')),
          Expanded(child: Text(value.trim().isEmpty ? '-' : value)),
        ],
      ),
    );
  }
}
