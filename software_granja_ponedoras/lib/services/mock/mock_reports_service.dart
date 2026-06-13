import '../../models/monthly_report.dart';

class MockReportsService {
  Future<List<MonthlyReport>> fetchMonthlyReports() async {
    await Future<void>.delayed(const Duration(milliseconds: 250));

    return const [
      MonthlyReport(
        mes: 5,
        anio: 2026,
        totalIngresos: 42500,
        totalEgresos: 28900,
        gananciaPerdida: 13600,
      ),
      MonthlyReport(
        mes: 4,
        anio: 2026,
        totalIngresos: 39800,
        totalEgresos: 27100,
        gananciaPerdida: 12700,
      ),
    ];
  }
}

