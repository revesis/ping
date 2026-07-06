import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ping/main.dart';

void main() {
  testWidgets('Ping screen shows host input and Start button', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const PingApp());

    expect(find.text('Ping'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Host or IP'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Start'), findsOneWidget);
  });
}
