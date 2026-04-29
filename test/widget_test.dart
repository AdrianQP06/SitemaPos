import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';

void main() {
  testWidgets('Smoke test de render básico', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: Text('Sistema de Venta y Control')),
      ),
    );
    expect(find.text('Sistema de Venta y Control'), findsOneWidget);
  });
}
