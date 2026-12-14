import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:campus_library/screens/book_form_screen.dart';

// Alone on the stack the form shows the list (the browser-reload case), so it
// needs a screen underneath. That screen exists only for the test.
Future<void> openForm(WidgetTester tester) async {
  await tester.pumpWidget(const MaterialApp(home: Scaffold()));
  Navigator.of(
    tester.element(find.byType(Scaffold)),
  ).push(MaterialPageRoute(builder: (_) => const BookFormScreen()));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the empty form shows both validation messages', (tester) async {
    await openForm(tester);

    await tester.tap(find.text('Save'));
    await tester.pump();

    expect(find.text('Enter the title'), findsOneWidget);
    expect(find.text('Enter the year, digits only'), findsOneWidget);
  });

  testWidgets('with the title filled in, only the year is still refused', (
    tester,
  ) async {
    await openForm(tester);

    await tester.enterText(find.byType(TextFormField).at(0), 'O Cortiço');
    await tester.enterText(find.byType(TextFormField).at(1), 'eighteen ninety');
    await tester.tap(find.text('Save'));
    await tester.pump();

    expect(find.text('Enter the title'), findsNothing);
    expect(find.text('Enter the year, digits only'), findsOneWidget);
  });
}
