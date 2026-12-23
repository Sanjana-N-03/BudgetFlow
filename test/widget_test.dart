import 'package:flutter_test/flutter_test.dart';
import 'package:budget_flow_flutter/main.dart';

void main() {
  testWidgets('BudgetFlow app loads successfully',
      (WidgetTester tester) async {
    await tester.pumpWidget(const BudgetFlowApp());

    await tester.pumpAndSettle();

    expect(find.byType(BudgetFlowApp), findsOneWidget);
  });
}