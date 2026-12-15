import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:untitled2/widgets/fx.dart';

void main() {
  test('greetingForNow returns a greeting', () {
    expect(greetingForNow(), isNotEmpty);
  });

  testWidgets('AnimatedCount counts up to its value', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: AnimatedCount(value: 7)));
    await tester.pumpAndSettle();
    expect(find.text('7'), findsOneWidget);
  });
}
