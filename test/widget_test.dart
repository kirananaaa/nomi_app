import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nomi_app/main.dart';

void main() {
  testWidgets('Nomi welcome smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const MaterialApp(home: Welcome()));

    // Verify that Nomi title is present.
    expect(find.text('Nomi'), findsOneWidget);
    expect(find.text('Mulai'), findsOneWidget);
  });
}
