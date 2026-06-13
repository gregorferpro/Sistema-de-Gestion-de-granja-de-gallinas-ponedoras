import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'controllers/auth_controller.dart';
import 'controllers/batches_controller.dart';
import 'controllers/clients_controller.dart';
import 'controllers/cart_controller.dart';
import 'controllers/dashboard_controller.dart';
import 'controllers/expenses_controller.dart';
import 'controllers/inventory_controller.dart';
import 'controllers/monitoring_controller.dart';
import 'controllers/notifications_controller.dart';
import 'controllers/orders_controller.dart';
import 'controllers/production_controller.dart';
import 'controllers/reports_controller.dart';
import 'controllers/sales_controller.dart';
import 'controllers/users_controller.dart';
import 'core/theme/app_theme.dart';
import 'routes/app_router.dart';
import 'services/api/api_client.dart';
import 'services/api/auth_api_service.dart';
import 'services/api/batches_api_service.dart';
import 'services/api/clients_api_service.dart';
import 'services/api/dashboard_api_service.dart';
import 'services/api/delivery_locations_api_service.dart';
import 'services/api/expenses_api_service.dart';
import 'services/api/inventory_api_service.dart';
import 'services/api/monitoring_api_service.dart';
import 'services/api/notifications_api_service.dart';
import 'services/api/orders_api_service.dart';
import 'services/api/production_api_service.dart';
import 'services/api/reports_api_service.dart';
import 'services/api/sales_api_service.dart';
import 'services/api/testimonials_api_service.dart';
import 'services/api/users_api_service.dart';

class PoultryFarmApp extends StatelessWidget {
  const PoultryFarmApp({super.key});

  @override
  Widget build(BuildContext context) {
    final apiClient = ApiClient();

    return MultiProvider(
      providers: [
        Provider<ApiClient>.value(value: apiClient),
        ChangeNotifierProvider(
          create: (_) =>
              AuthController(AuthApiService(apiClient), apiClient)
                ..loadSavedSession(),
        ),
        ChangeNotifierProvider(create: (_) => CartController()..loadCart()),
        ChangeNotifierProvider(
          create: (_) => DashboardController(
            DashboardApiService(
              reportsApiService: ReportsApiService(apiClient),
              ordersApiService: OrdersApiService(apiClient),
              batchesApiService: BatchesApiService(apiClient),
              monitoringApiService: MonitoringApiService(apiClient),
            ),
          ),
        ),
        Provider(create: (_) => InventoryApiService(apiClient)),
        Provider(create: (_) => ProductionApiService(apiClient)),
        Provider(create: (_) => MonitoringApiService(apiClient)),
        Provider(create: (_) => NotificationsApiService(apiClient)),
        Provider(create: (_) => UsersApiService(apiClient)),
        Provider(create: (_) => BatchesApiService(apiClient)),
        Provider(create: (_) => ExpensesApiService(apiClient)),
        Provider(create: (_) => ReportsApiService(apiClient)),
        Provider(create: (_) => TestimonialsApiService(apiClient)),
        Provider(create: (_) => DeliveryLocationsApiService(apiClient)),
        ChangeNotifierProvider(
          create: (_) => OrdersController(OrdersApiService(apiClient)),
        ),
        ChangeNotifierProvider(
          create: (_) => ClientsController(ClientsApiService(apiClient)),
        ),
        ChangeNotifierProvider(
          create: (_) => SalesController(SalesApiService(apiClient)),
        ),
        ChangeNotifierProvider(
          create: (context) => UsersController(context.read<UsersApiService>()),
        ),
        ChangeNotifierProvider(
          create: (context) =>
              BatchesController(context.read<BatchesApiService>()),
        ),
        ChangeNotifierProvider(
          create: (context) => ProductionController(
            context.read<ProductionApiService>(),
            context.read<BatchesApiService>(),
          ),
        ),
        ChangeNotifierProvider(
          create: (context) => MonitoringController(
            context.read<MonitoringApiService>(),
            context.read<BatchesApiService>(),
          ),
        ),
        ChangeNotifierProvider(
          create: (context) => NotificationsController(
            context.read<NotificationsApiService>(),
          ),
        ),
        ChangeNotifierProvider(
          create: (context) =>
              InventoryController(context.read<InventoryApiService>()),
        ),
        ChangeNotifierProvider(
          create: (context) =>
              ExpensesController(context.read<ExpensesApiService>()),
        ),
        ChangeNotifierProvider(
          create: (context) =>
              ReportsController(context.read<ReportsApiService>()),
        ),
      ],
      child: const _AppView(),
    );
  }
}

class _AppView extends StatefulWidget {
  const _AppView();

  @override
  State<_AppView> createState() => _AppViewState();
}

class _AppViewState extends State<_AppView> {
  GoRouter? _router;
  DateTime? _lastActivityAt;

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_handleKeyboardActivity);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _router ??= AppRouter.createRouter(context.read<AuthController>());
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_handleKeyboardActivity);
    super.dispose();
  }

  bool _handleKeyboardActivity(KeyEvent event) {
    _registerActivity();
    return false;
  }

  void _registerActivity() {
    final now = DateTime.now();
    if (_lastActivityAt != null &&
        now.difference(_lastActivityAt!) < const Duration(seconds: 1)) {
      return;
    }

    _lastActivityAt = now;
    if (!mounted) return;
    context.read<AuthController>().registerActivity();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _registerActivity(),
      onPointerSignal: (_) => _registerActivity(),
      child: MaterialApp.router(
        title: 'Sistema de Gestión Avícola',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        routerConfig: _router,
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [
          Locale('es', 'BO'),
          Locale('es'),
          Locale('en'),
        ],
        locale: const Locale('es', 'BO'),
      ),
    );
  }
}
