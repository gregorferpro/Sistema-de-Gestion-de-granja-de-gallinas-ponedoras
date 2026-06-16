import 'package:flutter_map/flutter_map.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../controllers/cart_controller.dart';
import '../../controllers/orders_controller.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/delivery_time_selector.dart';
import '../../models/delivery_location.dart';
import '../../services/api/api_client.dart';
import '../../services/api/delivery_locations_api_service.dart';
import 'widgets/client_premium_styles.dart';

class ClientCheckoutPage extends StatefulWidget {
  const ClientCheckoutPage({super.key});

  @override
  State<ClientCheckoutPage> createState() => _ClientCheckoutPageState();
}

class _ClientCheckoutPageState extends State<ClientCheckoutPage> {
  static const LatLng _defaultMapCenter = LatLng(-17.7833, -63.1821);

  final _formKey = GlobalKey<FormState>();
  final _addressController = TextEditingController();
  final _referenceController = TextEditingController();
  final _dateController = TextEditingController();
  final _timeController = TextEditingController();
  final _observationController = TextEditingController();

  final List<DeliveryLocation> _locations = [];
  bool _loadingLocations = false;
  bool _submitting = false;
  bool _createNewLocation = false;
  bool _showMapSelector = false;
  int? _selectedLocationId;
  DateTime? _deliveryDate;
  TimeOfDay? _deliveryTime;
  LatLng? _selectedMapLocation;
  String _paymentMethod = 'CASH';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadLocations();
    });
  }

  @override
  void dispose() {
    _addressController.dispose();
    _referenceController.dispose();
    _dateController.dispose();
    _timeController.dispose();
    _observationController.dispose();
    super.dispose();
  }

  Future<void> _loadLocations() async {
    setState(() => _loadingLocations = true);
    try {
      final items = await context
          .read<DeliveryLocationsApiService>()
          .getMyLocations();
      if (!mounted) return;
      setState(() {
        _locations
          ..clear()
          ..addAll(items);
        if (_locations.isNotEmpty) {
          _selectedLocationId ??= _locations.first.id;
          _createNewLocation = false;
        } else {
          _createNewLocation = true;
        }
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      _showMessage(error.message, isError: true);
    } catch (_) {
      if (!mounted) return;
      _showMessage('No se pudieron cargar las ubicaciones.', isError: true);
    } finally {
      if (mounted) {
        setState(() => _loadingLocations = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cartController = context.watch<CartController>();

    return AppShell(
      rol: AppConstants.roleClient,
      selectedPath: '/client/checkout',
      title: 'Checkout',
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: ClientPremiumStyles.backgroundGradient,
        ),
        child: cartController.isEmpty
            ? _EmptyCheckout(onGoCatalog: () => context.go('/client/catalog'))
            : Form(
                key: _formKey,
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _CheckoutHeader(
                        total: cartController.totalAmount,
                        onBackToCart: () => context.go('/client/cart'),
                      ),
                      const SizedBox(height: 14),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final desktop = constraints.maxWidth >= 1100;
                          final formPanels = Column(
                            children: [
                              _LocationPanel(
                                loading: _loadingLocations,
                                locations: _locations,
                                createNewLocation: _createNewLocation,
                                selectedLocationId: _selectedLocationId,
                                addressController: _addressController,
                                referenceController: _referenceController,
                                selectedMapLocation: _selectedMapLocation,
                                showMapSelector: _showMapSelector,
                                onToggleMapSelector: _toggleMapSelector,
                                onMapTap: _onMapTap,
                                onToggleNewLocation: (value) {
                                  setState(() => _createNewLocation = value);
                                },
                                onSelectedLocation: (value) {
                                  setState(() => _selectedLocationId = value);
                                },
                                onReload: _loadLocations,
                              ),
                              const SizedBox(height: 12),
                              _DeliveryPanel(
                                dateController: _dateController,
                                timeController: _timeController,
                                observationController: _observationController,
                                paymentMethod: _paymentMethod,
                                onPickDate: _pickDate,
                                onPickTime: _pickTime,
                                onPaymentChanged: (value) {
                                  if (value == null) return;
                                  setState(() => _paymentMethod = value);
                                },
                              ),
                            ],
                          );

                          final summaryPanel = _SummaryPanel(
                            cartController: cartController,
                            submitting: _submitting,
                            onSubmit: _submitting ? null : _submitOrder,
                            onBack: () => context.go('/client/cart'),
                          );

                          if (desktop) {
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(flex: 7, child: formPanels),
                                const SizedBox(width: 12),
                                Expanded(flex: 3, child: summaryPanel),
                              ],
                            );
                          }

                          return Column(
                            children: [
                              formPanels,
                              const SizedBox(height: 12),
                              summaryPanel,
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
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

  Future<void> _submitOrder() async {
    final cartController = context.read<CartController>();
    if (cartController.isEmpty) {
      _showMessage('No hay productos para confirmar.', isError: true);
      return;
    }
    if (!_formKey.currentState!.validate()) return;
    if (_deliveryDate == null || _deliveryTime == null) {
      _showMessage('Selecciona fecha y hora de entrega.', isError: true);
      return;
    }

    setState(() => _submitting = true);
    try {
      final locationsApi = context.read<DeliveryLocationsApiService>();
      final ordersController = context.read<OrdersController>();

      int? locationId = _selectedLocationId;
      final latitud = _roundCoordinate(_selectedMapLocation?.latitude);
      final longitud = _roundCoordinate(_selectedMapLocation?.longitude);
      final deliveryAddress = _deliveryAddressText();

      if ((_createNewLocation || locationId == null) &&
          _selectedMapLocation == null) {
        _showMessage(
          'Coloca la direccion de entrega en el mapa.',
          isError: true,
        );
        return;
      }

      if (_createNewLocation || locationId == null) {
        final location = await locationsApi.createLocation(
          direccion: deliveryAddress,
          referencia: _referenceController.text.trim(),
          latitud: latitud,
          longitud: longitud,
        );
        locationId = location.id;
      }

      final order = await ordersController.createClientOrderFromCart(
        items: cartController.items,
        metodoPago: _paymentMethod,
        fechaEntrega: _toIsoDate(_deliveryDate!),
        horaEntrega: _toIsoTime(_deliveryTime!),
        ubicacionEntregaId: locationId,
        deliveryAddress: deliveryAddress,
        deliveryReference: _referenceController.text.trim(),
        latitude: latitud,
        longitude: longitud,
        observation: _observationController.text.trim(),
      );

      if (order == null) {
        final error = ordersController.errorMessage;
        _showMessage(error ?? 'No se pudo confirmar el pedido.', isError: true);
        return;
      }

      await cartController.clearCart();
      if (!mounted) return;
      _showMessage('Pedido confirmado correctamente.');
      context.go('/client/order-estado');
    } on ApiException catch (error) {
      _showMessage(error.message, isError: true);
    } catch (_) {
      _showMessage('No se pudo confirmar el pedido.', isError: true);
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  String _toIsoDate(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }

  String _toIsoTime(TimeOfDay time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute:00';
  }

  String _deliveryAddressText() {
    final manual = _addressController.text.trim();
    if (manual.isNotEmpty) return manual;
    final point = _selectedMapLocation;
    if (point == null) return '';
    return 'Ubicacion seleccionada en el mapa (${point.latitude.toStringAsFixed(6)}, ${point.longitude.toStringAsFixed(6)})';
  }

  double? _roundCoordinate(double? value) {
    if (value == null) return null;
    return double.parse(value.toStringAsFixed(6));
  }

  void _toggleMapSelector() {
    final shouldOpen = !_showMapSelector;
    setState(() => _showMapSelector = shouldOpen);
  }

  void _onMapTap(LatLng position) {
    setState(() => _selectedMapLocation = position);
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError
            ? ClientPremiumStyles.danger
            : ClientPremiumStyles.green,
      ),
    );
  }
}

class _CheckoutHeader extends StatelessWidget {
  const _CheckoutHeader({required this.total, required this.onBackToCart});

  final double total;
  final VoidCallback onBackToCart;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: ClientPremiumStyles.panelDecoration(
        color: ClientPremiumStyles.panelSoft.withValues(alpha: 0.92),
        radius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Checkout de pedido',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: ClientPremiumStyles.textMain,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Completa ubicacion, fecha_entrega, hora_entrega y metodo_pago.',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: ClientPremiumStyles.textMuted,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Total: ${Formatters.currency(total)}',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: ClientPremiumStyles.eggYellow,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          OutlinedButton.icon(
            onPressed: onBackToCart,
            icon: const Icon(Icons.arrow_back_rounded),
            label: const Text('Volver al carrito'),
            style: OutlinedButton.styleFrom(
              foregroundColor: ClientPremiumStyles.textMain,
              side: const BorderSide(color: Color(0x66FFF8ED)),
            ),
          ),
        ],
      ),
    );
  }
}

class _LocationPanel extends StatelessWidget {
  const _LocationPanel({
    required this.loading,
    required this.locations,
    required this.createNewLocation,
    required this.selectedLocationId,
    required this.addressController,
    required this.referenceController,
    required this.selectedMapLocation,
    required this.showMapSelector,
    required this.onToggleMapSelector,
    required this.onMapTap,
    required this.onToggleNewLocation,
    required this.onSelectedLocation,
    required this.onReload,
  });

  final bool loading;
  final List<DeliveryLocation> locations;
  final bool createNewLocation;
  final int? selectedLocationId;
  final TextEditingController addressController;
  final TextEditingController referenceController;
  final LatLng? selectedMapLocation;
  final bool showMapSelector;
  final VoidCallback onToggleMapSelector;
  final ValueChanged<LatLng> onMapTap;
  final ValueChanged<bool> onToggleNewLocation;
  final ValueChanged<int> onSelectedLocation;
  final VoidCallback onReload;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: ClientPremiumStyles.panelDecoration(
        color: ClientPremiumStyles.panelDark.withValues(alpha: 0.9),
        radius: BorderRadius.circular(20),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Ubicacion de entrega',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: ClientPremiumStyles.textMain,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              IconButton(
                onPressed: loading ? null : onReload,
                icon: const Icon(
                  Icons.refresh_rounded,
                  color: ClientPremiumStyles.textMuted,
                ),
              ),
            ],
          ),
          if (loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 6),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          if (locations.isNotEmpty && !createNewLocation)
            RadioGroup<int>(
              groupValue: selectedLocationId,
              onChanged: (value) {
                if (value == null) return;
                onSelectedLocation(value);
              },
              child: Column(
                children: locations
                    .map(
                      (location) => Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0x33251A1A),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: ClientPremiumStyles.border),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Radio<int>(value: location.id),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    location.direccion,
                                    style: const TextStyle(
                                      color: ClientPremiumStyles.textMain,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    location.referencia.trim().isEmpty
                                        ? 'Sin referencia'
                                        : location.referencia.trim(),
                                    style: const TextStyle(
                                      color: ClientPremiumStyles.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          const SizedBox(height: 4),
          SwitchListTile(
            value: createNewLocation,
            contentPadding: EdgeInsets.zero,
            title: const Text(
              'Registrar nueva ubicacion',
              style: TextStyle(color: ClientPremiumStyles.textMain),
            ),
            onChanged: onToggleNewLocation,
          ),
          if (createNewLocation || locations.isEmpty) ...[
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: onToggleMapSelector,
                icon: Icon(
                  showMapSelector
                      ? Icons.layers_clear_rounded
                      : Icons.map_outlined,
                ),
                label: Text(
                  showMapSelector
                      ? 'Ocultar mapa'
                      : 'Colocar direccion de entrega',
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: ClientPremiumStyles.textMain,
                  side: const BorderSide(color: Color(0x66FFF8ED)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: referenceController,
              style: const TextStyle(color: ClientPremiumStyles.textMain),
              decoration: _fieldDecoration(
                'referencia',
                Icons.signpost_outlined,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              selectedMapLocation == null
                  ? 'Colocar direccion'
                  : 'Direccion marcada en el mapa: ${selectedMapLocation!.latitude.toStringAsFixed(6)}, ${selectedMapLocation!.longitude.toStringAsFixed(6)}',
              style: const TextStyle(
                color: ClientPremiumStyles.textMuted,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (showMapSelector) ...[
              const SizedBox(height: 12),
              Container(
                height: 320,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0x55FFF8ED)),
                ),
                clipBehavior: Clip.antiAlias,
                child: FlutterMap(
                  options: MapOptions(
                    initialCenter:
                        selectedMapLocation ??
                        _ClientCheckoutPageState._defaultMapCenter,
                    initialZoom: 13,
                    onTap: (_, point) => onMapTap(point),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName:
                          'com.example.software_granja_ponedoras',
                    ),
                    MarkerLayer(
                      markers: [
                        if (selectedMapLocation != null)
                          Marker(
                            point: selectedMapLocation!,
                            width: 44,
                            height: 44,
                            child: const Icon(
                              Icons.location_on_rounded,
                              color: ClientPremiumStyles.danger,
                              size: 42,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  InputDecoration _fieldDecoration(String label, IconData? icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: icon == null
          ? null
          : Icon(icon, color: ClientPremiumStyles.textMuted),
      labelStyle: const TextStyle(color: ClientPremiumStyles.textMuted),
      filled: true,
      fillColor: const Color(0x33241818),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0x55FFF8ED)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: ClientPremiumStyles.eggYellow),
      ),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    );
  }
}

class _DeliveryPanel extends StatelessWidget {
  const _DeliveryPanel({
    required this.dateController,
    required this.timeController,
    required this.observationController,
    required this.paymentMethod,
    required this.onPickDate,
    required this.onPickTime,
    required this.onPaymentChanged,
  });

  final TextEditingController dateController;
  final TextEditingController timeController;
  final TextEditingController observationController;
  final String paymentMethod;
  final VoidCallback onPickDate;
  final VoidCallback onPickTime;
  final ValueChanged<String?> onPaymentChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: ClientPremiumStyles.panelDecoration(
        color: ClientPremiumStyles.panelDark.withValues(alpha: 0.9),
        radius: BorderRadius.circular(20),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Fecha y pago',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: ClientPremiumStyles.textMain,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: dateController,
                  readOnly: true,
                  style: const TextStyle(color: ClientPremiumStyles.textMain),
                  decoration: _fieldDecoration(
                    'Fecha de entrega',
                    Icons.date_range_rounded,
                  ),
                  onTap: onPickDate,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Selecciona fecha';
                    }
                    return null;
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextFormField(
                  controller: timeController,
                  readOnly: true,
                  style: const TextStyle(color: ClientPremiumStyles.textMain),
                  decoration: _fieldDecoration(
                    'Hora de entrega',
                    Icons.schedule_rounded,
                  ),
                  onTap: onPickTime,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Selecciona hora';
                    }
                    return null;
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: paymentMethod,
            dropdownColor: const Color(0xFF261818),
            style: const TextStyle(color: ClientPremiumStyles.textMain),
            decoration: _fieldDecoration(
              'Metodo de pago',
              Icons.payments_rounded,
            ),
            items: const [
              DropdownMenuItem(value: 'CASH', child: Text('Efectivo')),
              DropdownMenuItem(value: 'QR', child: Text('QR')),
            ],
            onChanged: onPaymentChanged,
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: observationController,
            maxLines: 2,
            style: const TextStyle(color: ClientPremiumStyles.textMain),
            decoration: _fieldDecoration(
              'observacion (opcional)',
              Icons.notes_rounded,
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _fieldDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: ClientPremiumStyles.textMuted),
      labelStyle: const TextStyle(color: ClientPremiumStyles.textMuted),
      filled: true,
      fillColor: const Color(0x33241818),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0x55FFF8ED)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: ClientPremiumStyles.eggYellow),
      ),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    );
  }
}

class _SummaryPanel extends StatelessWidget {
  const _SummaryPanel({
    required this.cartController,
    required this.submitting,
    required this.onSubmit,
    required this.onBack,
  });

  final CartController cartController;
  final bool submitting;
  final VoidCallback? onSubmit;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: ClientPremiumStyles.panelDecoration(
        color: ClientPremiumStyles.panelSoft.withValues(alpha: 0.92),
        radius: BorderRadius.circular(20),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Resumen del pedido',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: ClientPremiumStyles.textMain,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 10),
          for (final item in cartController.items)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                '${item.categoriaHuevoLabel}: ${item.quantity} ${_unitLabel(item.tipoUnidad)} - ${Formatters.currency(item.subtotal)}',
                style: const TextStyle(color: ClientPremiumStyles.textMuted),
              ),
            ),
          const SizedBox(height: 10),
          Text(
            'Items: ${cartController.totalItems}',
            style: const TextStyle(color: ClientPremiumStyles.textMuted),
          ),
          Text(
            'Huevos equivalentes: ${cartController.totalEggs}',
            style: const TextStyle(color: ClientPremiumStyles.textMuted),
          ),
          Text(
            'Total: ${Formatters.currency(cartController.totalAmount)}',
            style: const TextStyle(
              color: ClientPremiumStyles.eggYellow,
              fontWeight: FontWeight.w900,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onSubmit,
              icon: submitting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.check_circle_rounded),
              label: Text(submitting ? 'Confirmando...' : 'Confirmar pedido'),
              style: FilledButton.styleFrom(
                backgroundColor: ClientPremiumStyles.premiumRed,
                foregroundColor: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onBack,
              icon: const Icon(Icons.arrow_back_rounded),
              label: const Text('Volver al carrito'),
              style: OutlinedButton.styleFrom(
                foregroundColor: ClientPremiumStyles.textMain,
                side: const BorderSide(color: Color(0x66FFF8ED)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _unitLabel(String unit) {
    return switch (unit) {
      'PACKAGE' => 'paquete',
      _ => 'maple',
    };
  }
}

class _EmptyCheckout extends StatelessWidget {
  const _EmptyCheckout({required this.onGoCatalog});

  final VoidCallback onGoCatalog;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: ClientPremiumStyles.panelDecoration(
          color: ClientPremiumStyles.panelDark.withValues(alpha: 0.92),
          radius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.shopping_cart_outlined,
              size: 44,
              color: ClientPremiumStyles.eggYellow,
            ),
            const SizedBox(height: 8),
            Text(
              'No hay productos en carrito',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: ClientPremiumStyles.textMain,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: onGoCatalog,
              icon: const Icon(Icons.storefront_rounded),
              label: const Text('Ir al catalogo'),
            ),
          ],
        ),
      ),
    );
  }
}
