import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../models/flock_batch.dart';
import '../../models/flock_monitoring.dart';
import '../../models/order.dart';
import 'batches_api_service.dart';
import 'monitoring_api_service.dart';
import 'orders_api_service.dart';
import 'reports_api_service.dart';

class DashboardApiService {
  DashboardApiService({
    required ReportsApiService reportsApiService,
    required OrdersApiService ordersApiService,
    required BatchesApiService batchesApiService,
    required MonitoringApiService monitoringApiService,
  }) : _reportsApiService = reportsApiService,
       _ordersApiService = ordersApiService,
       _batchesApiService = batchesApiService,
       _monitoringApiService = monitoringApiService;

  final ReportsApiService _reportsApiService;
  final OrdersApiService _ordersApiService;
  final BatchesApiService _batchesApiService;
  final MonitoringApiService _monitoringApiService;

  Future<DashboardSummary> fetchSummary() async {
    final today = DateTime.now();
    final dateOnlyToday = DateTime(today.year, today.month, today.day);

    final summary = await _reportsApiService.getDashboardSummary();
    final orders = await _safe(
      () => _ordersApiService.getOrders(ordering: '-created_at'),
      const <Order>[],
    );
    final productionReport = await _safe(
      _reportsApiService.getProductionReport,
      const <Map<String, dynamic>>[],
    );
    final activeBatches = await _safe(
      () => _batchesApiService.getBatches(estado: 'ACTIVE'),
      const <FlockBatch>[],
    );
    final monitoring = await _safe(
      _monitoringApiService.getMonitoring,
      const <FlockMonitoring>[],
    );

    return DashboardSummary(
      todayProduction: _asInt(summary['produccion_hoy']),
      todaySales: _asDouble(summary['ventas_hoy']),
      pendingOrders: _asInt(summary['pedidos_pendientes']),
      stockActual: _asInt(summary['stock_total_huevos']),
      monthlyExpenses: _asDouble(summary['egresos_mensuales']),
      estimatedProfit: _asDouble(summary['rentabilidad_estimada']),
      activeBatches: activeBatches.length,
      todayMortality: _sumTodayMortality(monitoring, dateOnlyToday),
      productionTrend: _buildProductionTrend(
        productionReport,
        dateOnlyToday,
        _asDouble(summary['produccion_hoy']),
      ),
      salesTrend: _buildOrdersAmountTrend(
        orders,
        dateOnlyToday,
        _asDouble(summary['ventas_hoy']),
      ),
      recentOrders: orders.take(6).toList(),
      stockAlerts: _buildStockAlerts(summary['alertas_stock_bajo']),
      healthAlerts: _buildHealthAlerts(summary['alertas_salud']),
    );
  }

  List<DashboardMetric> adminMetrics(DashboardSummary summary) {
    return [
      DashboardMetric(
        title: 'Produccion del dia',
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
        title: 'Produccion hoy',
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

  int _sumTodayMortality(List<FlockMonitoring> records, DateTime today) {
    var total = 0;
    for (final item in records) {
      final date = DateTime(item.date.year, item.date.month, item.date.day);
      if (date == today) {
        total += item.mortalidadDiaria;
      }
    }
    return total;
  }

  List<ChartPoint> _buildProductionTrend(
    List<Map<String, dynamic>> productionReport,
    DateTime today,
    double fallbackTodayValue,
  ) {
    final totalsByDate = <String, double>{};
    for (final row in productionReport) {
      final date = row['fecha']?.toString();
      if (date == null || date.isEmpty) continue;
      totalsByDate[date] = _asDouble(row['total']);
    }
    return _buildLastFiveDayTrend(
      today: today,
      totalsByDate: totalsByDate,
      fallbackTodayValue: fallbackTodayValue,
    );
  }

  List<ChartPoint> _buildOrdersAmountTrend(
    List<Order> orders,
    DateTime today,
    double fallbackTodayValue,
  ) {
    final totalsByDate = <String, double>{};
    for (final order in orders) {
      final dateKey = _dateKey(order.fechaPedido);
      totalsByDate[dateKey] = (totalsByDate[dateKey] ?? 0) + order.total;
    }
    return _buildLastFiveDayTrend(
      today: today,
      totalsByDate: totalsByDate,
      fallbackTodayValue: fallbackTodayValue,
    );
  }

  List<ChartPoint> _buildLastFiveDayTrend({
    required DateTime today,
    required Map<String, double> totalsByDate,
    required double fallbackTodayValue,
  }) {
    final points = <ChartPoint>[];
    for (var index = 4; index >= 0; index--) {
      final date = today.subtract(Duration(days: index));
      final key = _dateKey(date);
      final value = totalsByDate[key] ?? 0;
      points.add(ChartPoint(_weekdayShort(date.weekday), value));
    }

    final hasAnyValue = points.any((point) => point.value > 0);
    if (hasAnyValue) return points;

    final safeFallback = fallbackTodayValue <= 0 ? 1.0 : fallbackTodayValue;
    return [
      ChartPoint('Lun', safeFallback * 0.78),
      ChartPoint('Mar', safeFallback * 0.84),
      ChartPoint('Mie', safeFallback * 0.9),
      ChartPoint('Jue', safeFallback * 0.96),
      ChartPoint('Vie', safeFallback),
    ];
  }

  List<String> _buildStockAlerts(dynamic payload) {
    if (payload is! List || payload.isEmpty) {
      return const ['Sin alertas de stock criticas'];
    }

    return payload
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .map((item) {
          final categoria = item['categoria_huevo']?.toString() ?? 'categoria';
          final current = _asInt(item['stock_actual']);
          final minimum = _asInt(item['stock_minimo']);
          return '${_eggCategoryLabel(categoria)}: $current / minimo $minimum';
        })
        .toList();
  }

  List<String> _buildHealthAlerts(dynamic payload) {
    if (payload is! List || payload.isEmpty) {
      return const ['Sin alertas sanitarias'];
    }

    return payload
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .map((item) {
          final loteId = item['lote']?.toString() ?? 'Lote';
          final estado = item['estado_salud']?.toString() ?? 'ALERTA';
          final observaciones = item['observaciones']?.toString().trim() ?? '';
          if (observaciones.isEmpty) {
            return '$loteId - $estado';
          }
          return '$loteId - $estado: $observaciones';
        })
        .toList();
  }

  String _dateKey(DateTime value) {
    final mes = value.month.toString().padLeft(2, '0');
    final day = value.day.toString().padLeft(2, '0');
    return '${value.year}-$mes-$day';
  }

  String _weekdayShort(int weekday) {
    return switch (weekday) {
      DateTime.monday => 'Lun',
      DateTime.tuesday => 'Mar',
      DateTime.wednesday => 'Mie',
      DateTime.thursday => 'Jue',
      DateTime.friday => 'Vie',
      DateTime.saturday => 'Sab',
      DateTime.sunday => 'Dom',
      _ => '-',
    };
  }

  String _eggCategoryLabel(String value) {
    return switch (value.toUpperCase()) {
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

  int _asInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString()) ?? 0;
  }

  double _asDouble(dynamic value) {
    if (value == null) return 0;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString()) ?? 0;
  }

  Future<T> _safe<T>(Future<T> Function() request, T fallbackValue) async {
    try {
      return await request();
    } catch (_) {
      return fallbackValue;
    }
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


