import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../controllers/dashboard_controller.dart';
import '../../core/constants/app_constants.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/custom_button.dart';
import '../../core/widgets/dashboard_card.dart';
import '../../core/widgets/section_title.dart';
import '../../services/api/dashboard_api_service.dart';

class OperatorDashboardPage extends StatefulWidget {
  const OperatorDashboardPage({super.key});

  @override
  State<OperatorDashboardPage> createState() => _OperatorDashboardPageState();
}

class _OperatorDashboardPageState extends State<OperatorDashboardPage> {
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
      rol: AppConstants.roleOperator,
      selectedPath: '/operator',
      title: 'Panel operador',
      child: Consumer<DashboardController>(
        builder: (context, dashboardController, _) {
          final summary = dashboardController.summary;

          if (dashboardController.isLoading && summary == null) {
            return const Center(child: CircularProgressIndicator());
          }

          if (summary == null) {
            return const Center(
              child: Text('No hay datos operativos disponibles.'),
            );
          }

          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionTitle(
                  title: 'Panel operador',
                  subtitle:
                      'Registro diario de producción y monitoreo básico de lotes activos.',
                ),
                const SizedBox(height: 24),
                _OperatorMetricsGrid(
                  metrics: dashboardController.operatorMetrics,
                ),
                const SizedBox(height: 24),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Accesos rápidos',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            CustomButton(
                              label: 'Registrar producción',
                              icon: Icons.egg_rounded,
                              onPressed: () =>
                                  context.go('/operator/production'),
                            ),
                            CustomButton(
                              label: 'Registrar monitoreo',
                              icon: Icons.monitor_heart_rounded,
                              variant: CustomButtonVariant.secondary,
                              onPressed: () =>
                                  context.go('/operator/monitoring'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                _OperatorAlerts(summary: summary),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _OperatorMetricsGrid extends StatelessWidget {
  const _OperatorMetricsGrid({required this.metrics});

  final List<DashboardMetric> metrics;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final crossAxisCount = width >= 1000
            ? 4
            : width >= 640
            ? 2
            : 1;

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: width < 640 ? 1.55 : 1.45,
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

class _OperatorAlerts extends StatelessWidget {
  const _OperatorAlerts({required this.summary});

  final DashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Alertas sanitarias',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 14),
            for (final alert in summary.healthAlerts)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      color: Colors.orange,
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Text(alert)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

