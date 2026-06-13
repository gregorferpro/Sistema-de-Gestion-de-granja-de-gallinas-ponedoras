import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:software_granja_ponedoras/app.dart';

void main() {
  testWidgets('app renders public store landing page', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const PoultryFarmApp());
    await tester.pumpAndSettle();

    expect(find.text('Ver catalogo'), findsOneWidget);
    expect(find.text('Hacer pedido'), findsOneWidget);
  });
}
