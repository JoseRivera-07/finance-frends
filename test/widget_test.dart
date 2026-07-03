import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:finance_frends/app/app.dart';

void main() {
  testWidgets('App starts and shows placeholder home screen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: FinanceFrendsApp(),
      ),
    );

    expect(find.text('Finance Frends'), findsOneWidget);
    expect(find.byIcon(Icons.payments_outlined), findsOneWidget);
  });
}