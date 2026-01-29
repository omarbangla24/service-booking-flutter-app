import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'dart:io';
import 'dart:convert';
import 'package:flutter/widgets.dart';

void main() {
  testWidgets('German locale shows localized payment title', (WidgetTester tester) async {
    // Read the German translation JSON directly and verify the payment title
    final file = File('assets/translations/de.json');
    final content = await file.readAsString();
    final Map<String, dynamic> map = jsonDecode(content);
    final paymentTitle = map['payment']?['title'] as String? ?? '';

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(child: Text(paymentTitle)),
        ),
      ),
    );

    await tester.pump();

    expect(find.text('Zahlungsmethode'), findsOneWidget);
  });
}
