import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/dashboard_controller.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/dashboard_card.dart';
import '../../core/widgets/data_table_card.dart';
import '../../core/widgets/section_title.dart';
import '../../core/widgets/status_chip.dart';
import '../../services/api/dashboard_api_service.dart';

class AdminDashboardPage extends StatefulWidget {
  const AdminDashboardPage({super.key});

  @override
  State<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends State<AdminDashboardPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final dashboardController = context.read<DashboardController>();
      if (dashboardController.summary == null) {
        dashboardController.loadDashboard();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      rol: AppConstants.roleAdmin,
      selectedPath: '/admin',
      title: 'Dashboard',
      child: Consumer<DashboardController>(
        builder: (context, dashboardController, _) {
          final summary = dashboardController.summary;

          if (dashboardController.isLoading && summary == null) {
            return const Center(child: CircularProgressIndicator());
          }

          if (summary == null) {
            return Center(
              child: Text(
                dashboardController.errorMessage ??
                    'No hay datos disponibles para el dashboard.',
              ),
            );
          }

          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionTitle(
                  title: 'Panel superusuario',
                  subtitle:
                      'Indicadores estratégicos de producción, ventas, pedidos e inventario.',
                ),
                const SizedBox(height: 24),
                _MetricsGrid(metrics: dashboardController.adminMetrics),
                const SizedBox(height: 24),
                _DashboardCharts(summary: summary),
                const SizedBox(height: 24),
                _DashboardDetails(summary: summary),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _MetricsGrid extends StatelessWidget {
  const _MetricsGrid({required this.metrics});

  final List<DashboardMetric> metrics;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final crossAxisCount = width >= 1200
            ? 3
            : width >= 720
            ? 2
            : 1;

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: width < 720 ? 1.55 : 1.8,
          ),
          itemCount: metrics.length,
          itemBuilder: (context, index) {
            final metric = metrics[index];
            return DashboardCard(
              title: metric.title,
              value: metric.value,
              subtitle: metric.subtitle,
              icon: metric.icon,
              color: metric.color,
            );
          },
        );
      },
    );
  }
}

class _DashboardCharts extends StatelessWidget {
  const _DashboardCharts({required this.summary});

  final DashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 900;

        return Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            SizedBox(
              width: isWide ? (constraints.maxWidth - 16) / 2 : double.infinity,
              child: _TrendCard(
                title: 'Producción semanal',
                points: summary.productionTrend,
                color: AppTheme.accentGreen,
              ),
            ),
            SizedBox(
              width: isWide ? (constraints.maxWidth - 16) / 2 : double.infinity,
              child: _TrendCard(
                title: 'Pedidos semanales (monto)',
                points: summary.salesTrend,
                color: AppTheme.primaryGreen,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _TrendCard extends StatelessWidget {
  const _TrendCard({
    required this.title,
    required this.points,
    required this.color,
  });

  final String title;
  final List<ChartPoint> points;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final maxValue = points
        .map((point) => point.value)
        .reduce((a, b) => a > b ? a : b);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 18),
            SizedBox(
              height: 220,
              child: LineChart(
                LineChartData(
                  minY: 0,
                  maxY: maxValue * 1.18,
                  gridData: const FlGridData(show: false),
                  titlesData: const FlTitlesData(show: false),
                  borderData: FlBorderData(show: false),
                  lineBarsData: [
                    LineChartBarData(
                      spots: [
                        for (var i = 0; i < points.length; i++)
                          FlSpot(i.toDouble(), points[i].value),
                      ],
                      isCurved: true,
                      barWidth: 4,
                      color: color,
                      dotData: const FlDotData(show: true),
                      belowBarData: BarAreaData(
                        show: true,
                        color: color.withValues(alpha: 0.12),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashboardDetails extends StatelessWidget {
  const _DashboardDetails({required this.summary});

  final DashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 980;

        return Wrap(
          spacing: 16,
          runSpacing: 16,
          crossAxisAlignment: WrapCrossAlignment.start,
          children: [
            SizedBox(
              width: isWide ? constraints.maxWidth * 0.62 - 8 : double.infinity,
              child: DataTableCard(
                title: 'Pedidos recientes',
                columns: const [
                  DataColumn(label: Text('Cliente')),
                  DataColumn(label: Text('Entrega')),
                  DataColumn(label: Text('Total')),
                  DataColumn(label: Text('Estado')),
                ],
                rows: summary.recentOrders.map((order) {
                  return DataRow(
                    cells: [
                      DataCell(Text(order.clienteNombre)),
                      DataCell(
                        Text(
                          '${order.fechaEntrega == null ? 'Sin fecha' : Formatters.date(order.fechaEntrega!)} ${order.horaEntrega ?? ''}',
                        ),
                      ),
                      DataCell(Text(Formatters.currency(order.total))),
                      DataCell(StatusChip(label: order.estado)),
                    ],
                  );
                }).toList(),
              ),
            ),
            SizedBox(
              width: isWide ? constraints.maxWidth * 0.38 - 8 : double.infinity,
              child: Column(
                children: [
                  _AlertCard(
                    title: 'Alertas de stock',
                    icon: Icons.inventory_2_rounded,
                    alerts: summary.stockAlerts,
                    color: AppTheme.softYellow,
                  ),
                  const SizedBox(height: 16),
                  _AlertCard(
                    title: 'Alertas sanitarias',
                    icon: Icons.health_and_safety_rounded,
                    alerts: summary.healthAlerts,
                    color: AppTheme.danger,
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _AlertCard extends StatelessWidget {
  const _AlertCard({
    required this.title,
    required this.icon,
    required this.alerts,
    required this.color,
  });

  final String title;
  final IconData icon;
  final List<String> alerts;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color),
                const SizedBox(width: 10),
                Text(title, style: Theme.of(context).textTheme.titleLarge),
              ],
            ),
            const SizedBox(height: 16),
            for (final alert in alerts) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    margin: const EdgeInsets.only(top: 7),
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Text(alert)),
                ],
              ),
              const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
  }
}

