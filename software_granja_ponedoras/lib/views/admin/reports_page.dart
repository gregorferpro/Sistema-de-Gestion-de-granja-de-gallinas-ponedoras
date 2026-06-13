import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/reports_controller.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/custom_button.dart';
import '../../core/widgets/custom_text_field.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/section_title.dart';
import '../../models/monthly_report.dart';

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  final _monthController = TextEditingController();
  final _yearController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _monthController.text = now.month.toString();
    _yearController.text = now.year.toString();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ReportsController>().loadReports(
        mes: now.month,
        anio: now.year,
      );
    });
  }

  @override
  void dispose() {
    _monthController.dispose();
    _yearController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      rol: AppConstants.roleAdmin,
      selectedPath: '/admin/reports',
      title: 'Reportes',
      child: Consumer<ReportsController>(
        builder: (context, reportsController, _) {
          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionTitle(
                  title: 'Reportes y métricas',
                  subtitle:
                      'Analiza ventas, stock, pedidos y tendencias para tomar mejores decisiones.',
                ),
                if (reportsController.errorMessage != null) ...[
                  const SizedBox(height: 16),
                  _ErrorBanner(
                    message: reportsController.errorMessage!,
                    onRetry: () => _loadReports(reportsController),
                    onClose: reportsController.clearError,
                  ),
                ],
                const SizedBox(height: 20),
                _FiltersCard(
                  monthController: _monthController,
                  yearController: _yearController,
                  isLoading: reportsController.isLoading,
                  onApply: () => _loadReports(reportsController),
                  onClear: () => _clearFilters(reportsController),
                ),
                const SizedBox(height: 18),
                _SummarySection(
                  monthlyReport: reportsController.monthlyReport,
                  dashboardSummary: reportsController.dashboardSummary,
                  isLoading: reportsController.isLoading,
                ),
                const SizedBox(height: 18),
                _DataBlocksSection(
                  isLoading: reportsController.isLoading,
                  production: reportsController.production,
                  salesByCategory: reportsController.salesByCategory,
                  salesByClientType: reportsController.salesByClientType,
                  batchProfitability: reportsController.batchProfitability,
                  ordersByStatus: reportsController.ordersByStatus,
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _loadReports(ReportsController reportsController) {
    final mes = int.tryParse(_monthController.text.trim());
    final anio = int.tryParse(_yearController.text.trim());
    return reportsController.loadReports(mes: mes, anio: anio);
  }

  Future<void> _clearFilters(ReportsController reportsController) {
    final now = DateTime.now();
    _monthController.text = now.month.toString();
    _yearController.text = now.year.toString();
    return reportsController.loadReports(mes: now.month, anio: now.year);
  }
}

class _FiltersCard extends StatelessWidget {
  const _FiltersCard({
    required this.monthController,
    required this.yearController,
    required this.isLoading,
    required this.onApply,
    required this.onClear,
  });

  final TextEditingController monthController;
  final TextEditingController yearController;
  final bool isLoading;
  final VoidCallback onApply;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Wrap(
          spacing: 12,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.end,
          children: [
            SizedBox(
              width: 140,
              child: CustomTextField(
                label: 'Mes',
                controller: monthController,
                keyboardType: TextInputType.number,
                prefixIcon: Icons.calendar_month_rounded,
              ),
            ),
            SizedBox(
              width: 160,
              child: CustomTextField(
                label: 'Año',
                controller: yearController,
                keyboardType: TextInputType.number,
                prefixIcon: Icons.event_rounded,
              ),
            ),
            CustomButton(
              label: 'Actualizar',
              icon: Icons.refresh_rounded,
              onPressed: isLoading ? null : onApply,
            ),
            CustomButton(
              label: 'Mes actual',
              icon: Icons.today_rounded,
              variant: CustomButtonVariant.secondary,
              onPressed: isLoading ? null : onClear,
            ),
          ],
        ),
      ),
    );
  }
}

class _SummarySection extends StatelessWidget {
  const _SummarySection({
    required this.monthlyReport,
    required this.dashboardSummary,
    required this.isLoading,
  });

  final MonthlyReport? monthlyReport;
  final Map<String, dynamic> dashboardSummary;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    if (isLoading && monthlyReport == null && dashboardSummary.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(28),
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    if (monthlyReport == null && dashboardSummary.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(18),
          child: EmptyState(
            title: 'Aún no hay datos suficientes para generar reportes',
            message:
                'Registra producción, ventas y egresos para visualizar indicadores.',
            icon: Icons.insights_outlined,
          ),
        ),
      );
    }

    final productionToday = _toNum(dashboardSummary['production_today']);
    final salesToday = _toNum(dashboardSummary['sales_today']);
    final pendingOrders = _toNum(dashboardSummary['pending_orders']);
    final deliveredOrders = _toNum(dashboardSummary['delivered_orders']);
    final totalEggStock = _toNum(dashboardSummary['total_egg_stock']);
    final monthlyExpenses = _toNum(dashboardSummary['monthly_expenses']);
    final estimatedProfitability = _toNum(
      dashboardSummary['estimated_profitability'],
    );
    final totalIngresos = monthlyReport?.totalIngresos ?? 0;
    final totalEgresos = monthlyReport?.totalEgresos ?? 0;
    final gananciaPerdida = monthlyReport?.gananciaPerdida ?? 0;

    final cards = [
      _SummaryMetric(
        'Producción del día',
        '$productionToday',
        Icons.egg_rounded,
      ),
      _SummaryMetric(
        'Ventas del día',
        Formatters.currency(salesToday),
        Icons.sell_rounded,
      ),
      _SummaryMetric(
        'Pedidos pendientes',
        '$pendingOrders',
        Icons.pending_actions_rounded,
      ),
      _SummaryMetric(
        'Pedidos entregados',
        '$deliveredOrders',
        Icons.local_shipping_rounded,
      ),
      _SummaryMetric(
        'Stock total de huevos',
        '$totalEggStock',
        Icons.inventory_2_rounded,
      ),
      _SummaryMetric(
        'Egresos del mes',
        Formatters.currency(monthlyExpenses),
        Icons.payments_rounded,
      ),
      _SummaryMetric(
        'Rentabilidad estimada',
        Formatters.currency(estimatedProfitability),
        Icons.trending_up_rounded,
      ),
      _SummaryMetric(
        'Ingreso mensual',
        Formatters.currency(totalIngresos),
        Icons.account_balance_wallet_rounded,
      ),
      _SummaryMetric(
        'Egreso mensual',
        Formatters.currency(totalEgresos),
        Icons.money_off_csred_rounded,
      ),
      _SummaryMetric(
        'Ganancia/Pérdida',
        Formatters.currency(gananciaPerdida),
        Icons.analytics_rounded,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1200
            ? 5
            : constraints.maxWidth >= 950
            ? 4
            : constraints.maxWidth >= 680
            ? 3
            : 2;

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: cards.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 2.1,
          ),
          itemBuilder: (context, index) => cards[index],
        );
      },
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric(this.label, this.value, this.icon);

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border),
      ),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppTheme.primaryGreen.withValues(alpha: 0.11),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 20, color: AppTheme.primaryGreen),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppTheme.textMuted,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppTheme.textDark,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DataBlocksSection extends StatelessWidget {
  const _DataBlocksSection({
    required this.isLoading,
    required this.production,
    required this.salesByCategory,
    required this.salesByClientType,
    required this.batchProfitability,
    required this.ordersByStatus,
  });

  final bool isLoading;
  final List<Map<String, dynamic>> production;
  final List<Map<String, dynamic>> salesByCategory;
  final List<Map<String, dynamic>> salesByClientType;
  final List<Map<String, dynamic>> batchProfitability;
  final List<Map<String, dynamic>> ordersByStatus;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _DataCard(
          title: 'Producción semanal',
          isLoading: isLoading,
          emptyTitle: 'Sin datos de producción',
          rows: production.map((item) {
            final date = item['fecha']?.toString() ?? '-';
            final loteId = item['batch__code']?.toString() ?? '-';
            final total = _toNum(item['total']);
            return _ReportRow(
              label: '$date · Lote $loteId',
              value: '$total unidades',
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        _DataCard(
          title: 'Ventas por categoría',
          isLoading: isLoading,
          emptyTitle: 'Sin datos de ventas por categoría',
          rows: salesByCategory.map((item) {
            final categoria = _eggCategoryLabel(
              item['categoria_huevo']?.toString() ?? '',
            );
            final quantity = _toNum(item['cantidad']);
            final total = _toNum(item['total']);
            return _ReportRow(
              label: '$categoria ($quantity unidades)',
              value: Formatters.currency(total),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        _DataCard(
          title: 'Ventas por tipo de cliente',
          isLoading: isLoading,
          emptyTitle: 'Sin datos de tipo de cliente',
          rows: salesByClientType.map((item) {
            final type = _clientTypeLabel(
              item['client__client_type']?.toString() ?? '',
            );
            final count = _toNum(item['sales_count']);
            final total = _toNum(item['total']);
            return _ReportRow(
              label: '$type ($count ventas)',
              value: Formatters.currency(total),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        _DataCard(
          title: 'Rentabilidad por lote',
          isLoading: isLoading,
          emptyTitle: 'Sin datos de rentabilidad por lote',
          rows: batchProfitability.map((item) {
            final loteId = item['lote']?.toString() ?? '-';
            final income = _toNum(item['total_ingresos']);
            final expenses = _toNum(item['total_egresos']);
            final profit = _toNum(item['ganancia_perdida']);
            return _ReportRow(
              label:
                  '$loteId · Ingreso ${Formatters.currency(income)} / Egreso ${Formatters.currency(expenses)}',
              value: Formatters.currency(profit),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        _DataCard(
          title: 'Pedidos por estado',
          isLoading: isLoading,
          emptyTitle: 'Sin datos de pedidos por estado',
          rows: ordersByStatus.map((item) {
            final estado = _orderStatusLabel(item['estado']?.toString() ?? '');
            final count = _toNum(item['count']);
            return _ReportRow(label: estado, value: '$count pedidos');
          }).toList(),
        ),
      ],
    );
  }
}

class _DataCard extends StatelessWidget {
  const _DataCard({
    required this.title,
    required this.rows,
    required this.emptyTitle,
    required this.isLoading,
  });

  final String title;
  final List<_ReportRow> rows;
  final String emptyTitle;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            if (isLoading && rows.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (rows.isEmpty)
              EmptyState(
                title: emptyTitle,
                message:
                    'Aún no hay datos suficientes para generar reportes. Registra producción, ventas y egresos para visualizar indicadores.',
                icon: Icons.insights_outlined,
              )
            else
              Column(
                children: rows
                    .map(
                      (row) => Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          color: AppTheme.surface,
                          border: Border.all(color: AppTheme.border),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                row.label,
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(
                                      color: AppTheme.textDark,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 0,
                                    ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              row.value,
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(
                                    color: AppTheme.primaryGreen,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    )
                    .toList(),
              ),
          ],
        ),
      ),
    );
  }
}

class _ReportRow {
  const _ReportRow({required this.label, required this.value});

  final String label;
  final String value;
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

double _toNum(dynamic value) {
  if (value == null) return 0;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString()) ?? 0;
}

String _eggCategoryLabel(String value) {
  return switch (value.trim().toUpperCase()) {
    'FIRST' => 'Primera',
    'SECOND' => 'Segunda',
    'THIRD' => 'Tercera',
    'FOURTH' => 'Cuarta',
    'FIFTH' => 'Quinta',
    'CRACKED' => 'Picado',
    'STAINED' => 'Manchado',
    'EXTRA' => 'Extra',
    _ => value.trim().isEmpty ? '-' : value.trim(),
  };
}

String _clientTypeLabel(String value) {
  return switch (value.trim().toUpperCase()) {
    'DISTRIBUTOR' => 'Distribuidor',
    'STORE' => 'Tienda',
    'FINAL_CONSUMER' => 'Consumidor final',
    _ => value.trim().isEmpty ? '-' : value.trim(),
  };
}

String _orderStatusLabel(String value) {
  return switch (value.trim().toUpperCase()) {
    'PENDING' => 'Pendiente',
    'CONFIRMED' => 'Confirmado',
    'IN_PREPARATION' => 'En preparación',
    'DELIVERED' => 'Entregado',
    'CANCELLED' => 'Cancelado',
    'REJECTED' => 'Rechazado',
    _ => value.trim().isEmpty ? '-' : value.trim(),
  };
}


