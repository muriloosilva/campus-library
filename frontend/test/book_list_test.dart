import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

import 'package:campus_library/repositories/book_repository.dart';
import 'package:campus_library/repositories/user_repository.dart';
import 'package:campus_library/screens/books_screen.dart';
import 'package:campus_library/services/book_service.dart';
import 'package:campus_library/services/session_service.dart';

// Opens the list with a fake API that answers every request with this body.
Future<void> openList(WidgetTester tester, String apiResponse) async {
  final api = MockClient((request) async => http.Response(apiResponse, 200));
  final session = SessionService(UserRepository());
  session.token = 'a-token';
  final books = BookService(BookRepository(client: api), session);

  await tester.pumpWidget(
    Provider.value(
      value: books,
      child: const MaterialApp(home: BooksScreen()),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the list shows the book the API returned', (tester) async {
    await openList(
      tester,
      '[{"id": 1, "title": "Dom Casmurro", "year": 1899, "available": true}]',
    );

    expect(find.text('Dom Casmurro'), findsOneWidget);
    expect(find.text('No books yet.'), findsNothing);
  });

  testWidgets('with no books, the list says it is empty', (tester) async {
    await openList(tester, '[]');

    expect(find.text('No books yet.'), findsOneWidget);
  });
}
