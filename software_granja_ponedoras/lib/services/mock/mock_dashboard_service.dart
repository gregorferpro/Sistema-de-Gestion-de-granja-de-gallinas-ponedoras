import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../models/order.dart';

class MockDashboardService {
  Future<DashboardSummary> fetchSummary() async {
    await Future<void>.delayed(const Duration(milliseconds: 350));

    final now = DateTime.now();

    return DashboardSummary(
      todayProduction: 1860,
      todaySales: 3450,
      pendingOrders: 7,
      stockActual: 4120,
      monthlyExpenses: 12800,
      estimatedProfit: 9150,
      activeBatches: 4,
      todayMortality: 3,
      productionTrend: const [
        ChartPoint('Lun', 1520),
        ChartPoint('Mar', 1680),
        ChartPoint('Mie', 1605),
        ChartPoint('Jue', 1740),
        ChartPoint('Vie', 1860),
      ],
      salesTrend: const [
        ChartPoint('Lun', 2300),
        ChartPoint('Mar', 2600),
        ChartPoint('Mie', 2450),
        ChartPoint('Jue', 3050),
        ChartPoint('Vie', 3450),
      ],
      recentOrders: [
        Order(
          id: 1021,
          clienteNombre: 'Tienda San Miguel',
          fechaPedido: now,
          fechaEntrega: now.add(const Duration(days: 1)),
          horaEntrega: '09:30',
          metodoPago: 'QR',
          estado: 'PENDING',
          total: 420,
          inventarioDescontado: false,
        ),
        Order(
          id: 1020,
          clienteNombre: 'Distribuidora Norte',
          fechaPedido: now,
          fechaEntrega: now,
          horaEntrega: '15:00',
          metodoPago: 'CASH',
          estado: 'CONFIRMED',
          total: 980,
          inventarioDescontado: false,
        ),
        Order(
          id: 1019,
          clienteNombre: 'Cliente Particular',
          fechaPedido: now,
          fechaEntrega: now,
          horaEntrega: '17:30',
          metodoPago: 'CASH',
          estado: 'IN_PREPARATION',
          total: 130,
          inventarioDescontado: false,
        ),
      ],
      stockAlerts: const [
        'Stock bajo en huevo picado',
        'Insumo alimento inicial por debajo del minimo',
      ],
      healthAlerts: const [
        'Lote L-2026-02 con humedad elevada',
        'Programar refuerzo sanitario semanal',
      ],
    );
  }

  List<DashboardMetric> adminMetrics(DashboardSummary summary) {
    return [
      DashboardMetric(
        title: 'Producción del dia',
        value: '${summary.todayProduction}',
        subtitle: 'huevos registrados',
        icon: Icons.egg_rounded,
        color: AppTheme.accentGreen,
      ),
      DashboardMetric(
        title: 'Ventas del dia',
        value: 'Bs ${summary.todaySales.toStringAsFixed(0)}',
        subtitle: 'ingresos estimados',
        icon: Icons.point_of_sale_rounded,
        color: AppTheme.primaryGreen,
      ),
      DashboardMetric(
        title: 'Pedidos pendientes',
        value: '${summary.pendingOrders}',
        subtitle: 'requieren revision',
        icon: Icons.assignment_late_rounded,
        color: AppTheme.softYellow,
      ),
      DashboardMetric(
        title: 'Stock actual',
        value: '${summary.stockActual}',
        subtitle: 'huevos disponibles',
        icon: Icons.inventory_2_rounded,
        color: AppTheme.warmBrown,
      ),
      DashboardMetric(
        title: 'Egresos del mes',
        value: 'Bs ${summary.monthlyExpenses.toStringAsFixed(0)}',
        subtitle: 'costos operativos',
        icon: Icons.payments_rounded,
        color: AppTheme.danger,
      ),
      DashboardMetric(
        title: 'Rentabilidad estimada',
        value: 'Bs ${summary.estimatedProfit.toStringAsFixed(0)}',
        subtitle: 'ciclo actual',
        icon: Icons.trending_up_rounded,
        color: AppTheme.accentGreen,
      ),
    ];
  }

  List<DashboardMetric> operatorMetrics(DashboardSummary summary) {
    return [
      DashboardMetric(
        title: 'Producción hoy',
        value: '${summary.todayProduction}',
        subtitle: 'huevos cargados',
        icon: Icons.egg_rounded,
        color: AppTheme.accentGreen,
      ),
      DashboardMetric(
        title: 'Lotes activos',
        value: '${summary.activeBatches}',
        subtitle: 'en seguimiento',
        icon: Icons.view_module_rounded,
        color: AppTheme.primaryGreen,
      ),
      DashboardMetric(
        title: 'Mortalidad registrada',
        value: '${summary.todayMortality}',
        subtitle: 'aves hoy',
        icon: Icons.monitor_heart_rounded,
        color: AppTheme.danger,
      ),
      DashboardMetric(
        title: 'Alertas sanitarias',
        value: '${summary.healthAlerts.length}',
        subtitle: 'pendientes',
        icon: Icons.health_and_safety_rounded,
        color: AppTheme.softYellow,
      ),
    ];
  }
}

class DashboardSummary {
  const DashboardSummary({
    required this.todayProduction,
    required this.todaySales,
    required this.pendingOrders,
    required this.stockActual,
    required this.monthlyExpenses,
    required this.estimatedProfit,
    required this.activeBatches,
    required this.todayMortality,
    required this.productionTrend,
    required this.salesTrend,
    required this.recentOrders,
    required this.stockAlerts,
    required this.healthAlerts,
  });

  final int todayProduction;
  final double todaySales;
  final int pendingOrders;
  final int stockActual;
  final double monthlyExpenses;
  final double estimatedProfit;
  final int activeBatches;
  final int todayMortality;
  final List<ChartPoint> productionTrend;
  final List<ChartPoint> salesTrend;
  final List<Order> recentOrders;
  final List<String> stockAlerts;
  final List<String> healthAlerts;
}

class ChartPoint {
  const ChartPoint(this.label, this.value);

  final String label;
  final double value;
}

class DashboardMetric {
  const DashboardMetric({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.color,
  });

  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;
}

