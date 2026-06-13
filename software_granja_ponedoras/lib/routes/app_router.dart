import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../controllers/auth_controller.dart';
import '../core/constants/app_constants.dart';
import '../views/admin/admin_dashboard_page.dart';
import '../views/admin/batches_page.dart';
import '../views/admin/clients_page.dart';
import '../views/admin/expenses_page.dart';
import '../views/admin/inventory_page.dart';
import '../views/admin/monitoring_page.dart';
import '../views/admin/orders_page.dart';
import '../views/admin/production_page.dart';
import '../views/admin/reports_page.dart';
import '../views/admin/sales_page.dart';
import '../views/admin/users_page.dart';
import '../views/auth/forgot_password_page.dart';
import '../views/auth/login_page.dart';
import '../views/auth/register_page.dart';
import '../views/client/client_home_page.dart';
import '../views/client/client_info_page.dart';
import '../views/client/client_cart_page.dart';
import '../views/client/client_catalog_page.dart';
import '../views/client/client_checkout_page.dart';
import '../views/client/create_order_page.dart';
import '../views/client/order_status_page.dart';
import '../views/client/client_profile_page.dart';
import '../views/operator/operator_dashboard_page.dart';
import '../views/operator/operator_monitoring_page.dart';
import '../views/operator/operator_production_page.dart';
import '../views/public/landing_page.dart';
import '../views/public/public_cart_page.dart';

class AppRouter {
  static GoRouter createRouter(AuthController authController) {
    return GoRouter(
      initialLocation: '/',
      refreshListenable: authController,
      redirect: (context, state) {
        final location = state.uri.path;
        final userRole =
            (authController.currentUser?.rol ?? authController.userRole)
                ?.toUpperCase();
        final isAuthenticated = authController.isAuthenticated;

        final publicRoutes = {
          '/',
          '/public',
          '/public/cart',
          '/login',
          '/register',
          '/forgot-contrasena',
          '/reset-contrasena',
        };

        if (!isAuthenticated && !publicRoutes.contains(location)) {
          final loginUri = Uri(
            path: '/login',
            queryParameters: {'next': state.uri.toString()},
          );
          return loginUri.toString();
        }

        if (isAuthenticated &&
            (location == '/login' || location == '/register')) {
          final next = state.uri.queryParameters['next']?.trim();
          if ((authController.currentUser?.rol ?? authController.userRole)
                  ?.toUpperCase() ==
              AppConstants.roleClient) {
            if (next != null && next.isNotEmpty) {
              return next;
            }
          }
          return authController.homePath;
        }

        if (location.startsWith('/admin') &&
            userRole != AppConstants.roleAdmin) {
          return authController.homePath;
        }

        if (location.startsWith('/operator') &&
            userRole != AppConstants.roleOperator) {
          return authController.homePath;
        }

        if (location.startsWith('/client') &&
            userRole != AppConstants.roleClient) {
          return authController.homePath;
        }

        return null;
      },
      routes: [
        GoRoute(
          path: '/',
          pageBuilder: (context, state) => _page(const LandingPage()),
        ),
        GoRoute(
          path: '/public',
          pageBuilder: (context, state) => _page(const LandingPage()),
        ),
        GoRoute(
          path: '/public/cart',
          pageBuilder: (context, state) {
            final params = state.uri.queryParameters;
            return _page(
              PublicCartPage(
                pendingCategory: params['add'],
                pendingUnitType: params['unidad'],
                pendingQuantity: int.tryParse(params['qty'] ?? ''),
              ),
            );
          },
        ),
        GoRoute(
          path: '/login',
          pageBuilder: (context, state) => _page(
            LoginPage(
              nextPath: state.uri.queryParameters['next'],
              autoGoogleSignIn:
                  state.uri.queryParameters['provider'] == 'google',
            ),
          ),
        ),
        GoRoute(
          path: '/register',
          pageBuilder: (context, state) =>
              _page(RegisterPage(nextPath: state.uri.queryParameters['next'])),
        ),
        GoRoute(
          path: '/forgot-contrasena',
          pageBuilder: (context, state) => _page(const ForgotPasswordPage()),
        ),
        GoRoute(
          path: '/reset-contrasena',
          pageBuilder: (context, state) => _page(
            ForgotPasswordPage(
              uid: state.uri.queryParameters['uid'],
              token: state.uri.queryParameters['token'],
            ),
          ),
        ),
        GoRoute(
          path: '/client',
          pageBuilder: (context, state) => _page(const ClientHomePage()),
        ),
        GoRoute(
          path: '/client/catalog',
          pageBuilder: (context, state) => _page(const ClientCatalogPage()),
        ),
        GoRoute(
          path: '/client/cart',
          pageBuilder: (context, state) => _page(const ClientCartPage()),
        ),
        GoRoute(
          path: '/client/checkout',
          pageBuilder: (context, state) => _page(const ClientCheckoutPage()),
        ),
        GoRoute(
          path: '/client/profile',
          pageBuilder: (context, state) => _page(const ClientProfilePage()),
        ),
        GoRoute(
          path: '/client/info',
          pageBuilder: (context, state) => _page(const ClientInfoPage()),
        ),
        GoRoute(
          path: '/client/order',
          pageBuilder: (context, state) => _page(const CreateOrderPage()),
        ),
        GoRoute(
          path: '/client/order-estado',
          pageBuilder: (context, state) => _page(const OrderStatusPage()),
        ),
        GoRoute(
          path: '/operator',
          pageBuilder: (context, state) => _page(const OperatorDashboardPage()),
        ),
        GoRoute(
          path: '/operator/production',
          pageBuilder: (context, state) =>
              _page(const OperatorProductionPage()),
        ),
        GoRoute(
          path: '/operator/monitoring',
          pageBuilder: (context, state) =>
              _page(const OperatorMonitoringPage()),
        ),
        GoRoute(
          path: '/admin',
          pageBuilder: (context, state) => _page(const AdminDashboardPage()),
        ),
        GoRoute(
          path: '/admin/users',
          pageBuilder: (context, state) => _page(const UsersPage()),
        ),
        GoRoute(
          path: '/admin/clients',
          pageBuilder: (context, state) => _page(const ClientsPage()),
        ),
        GoRoute(
          path: '/admin/batches',
          pageBuilder: (context, state) => _page(const BatchesPage()),
        ),
        GoRoute(
          path: '/admin/monitoring',
          pageBuilder: (context, state) => _page(const MonitoringPage()),
        ),
        GoRoute(
          path: '/admin/production',
          pageBuilder: (context, state) => _page(const ProductionPage()),
        ),
        GoRoute(
          path: '/admin/orders',
          pageBuilder: (context, state) => _page(const OrdersPage()),
        ),
        GoRoute(
          path: '/admin/sales',
          pageBuilder: (context, state) => _page(const SalesPage()),
        ),
        GoRoute(
          path: '/admin/inventory',
          pageBuilder: (context, state) => _page(const InventoryPage()),
        ),
        GoRoute(
          path: '/admin/expenses',
          pageBuilder: (context, state) => _page(const ExpensesPage()),
        ),
        GoRoute(
          path: '/admin/reports',
          pageBuilder: (context, state) => _page(const ReportsPage()),
        ),
      ],
    );
  }

  static CustomTransitionPage<void> _page(Widget child) {
    return CustomTransitionPage<void>(
      child: child,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(opacity: animation, child: child);
      },
    );
  }
}

