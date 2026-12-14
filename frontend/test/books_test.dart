import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:campus_library/routes.dart';
import 'package:campus_library/screens/book_form_screen.dart';
import 'package:campus_library/screens/book_screen.dart';
import 'package:campus_library/screens/books_screen.dart';

import 'support.dart';

void main() {
  // The four states of the books screen: list, empty, error and loading.
  testWidgets('the books screen shows the list: one ListTile per book', (
    tester,
  ) async {
    await openBooks(tester, fakeBooksApi(200, twoBooks));

    expect(find.byType(ListTile), findsNWidgets(2));
    expect(find.text('Dom Casmurro'), findsOneWidget);
    expect(find.text('1938'), findsOneWidget);
  });

  testWidgets('with no books, the screen says the list is empty', (
    tester,
  ) async {
    await openBooks(tester, fakeBooksApi(200, []));

    expect(find.text('No books yet.'), findsOneWidget);
    expect(find.byType(ListTile), findsNothing);
  });

  testWidgets(
    'with the API down, the error shows; Try again requests once more',
    (tester) async {
      var apiUp = false;
      final books = MockClient((request) async {
        if (!apiUp) {
          throw http.ClientException('Failed to fetch');
        }
        return http.Response(jsonEncode(twoBooks), 200);
      });
      await openBooks(tester, books);
      expect(find.text('Could not load the books'), findsOneWidget);
      expect(
        find.text('Could not reach the API. Is it running?'),
        findsOneWidget,
      );

      apiUp = true;
      await tester.tap(find.widgetWithText(ElevatedButton, 'Try again'));
      await tester.pumpAndSettle();

      expect(find.text('Dom Casmurro'), findsOneWidget);
      expect(find.text('Try again'), findsNothing);
    },
  );

  testWidgets(
    'until the response arrives, the screen shows the loading indicator',
    (tester) async {
      final response = Completer<http.Response>();
      final session = fakeSession(
        saved: {'token': 'token-for-ana@example.com'},
      );
      await session.restore();
      await tester.pumpWidget(
        fakeApp(session, books: MockClient((request) => response.future)),
      );
      await tester.tap(find.text('View books'));
      // No pumpAndSettle: the spinner animates forever and it would never settle.
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      response.complete(http.Response(jsonEncode(twoBooks), 200));
      await tester.pumpAndSettle();

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('Dom Casmurro'), findsOneWidget);
    },
  );

  testWidgets('tapping a book opens the detail, which fetches the book by id', (
    tester,
  ) async {
    await openBooks(tester, fakeBooksApi(200, twoBooks));
    requests = 0;

    await tester.tap(find.text('Vidas Secas'));
    await tester.pumpAndSettle();

    expect(find.byType(BookScreen), findsOneWidget);
    expect(find.text('1938'), findsOneWidget);
    expect(find.text('Checked out'), findsOneWidget);
    expect(requests, 1);
  });

  testWidgets(
    'the detail of a book that no longer exists shows the API error',
    (tester) async {
      await openBooks(tester, fakeBooksApi(200, twoBooks));

      Navigator.of(
        tester.element(find.byType(BooksScreen)),
      ).pushNamed(AppRoutes.book, arguments: 99);
      await tester.pumpAndSettle();

      expect(find.text('Could not load the book'), findsOneWidget);
      expect(find.text('Book 99 not found'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
    },
  );

  testWidgets(
    'without the id in the route (reload on the detail), the screen shows the list',
    (tester) async {
      await openBooks(tester, fakeBooksApi(200, twoBooks));

      Navigator.of(
        tester.element(find.byType(BooksScreen)),
      ).pushNamed(AppRoutes.book);
      await tester.pumpAndSettle();

      expect(find.byType(BookScreen), findsOneWidget);
      expect(find.text('Dom Casmurro'), findsOneWidget);
    },
  );

  // The form: create, validation on both ends, edit and delete.
  testWidgets(
    '+ opens the empty form, and saving puts the new book in the list',
    (tester) async {
      await openBooks(tester, fakeCollection());

      await fillBookForm(tester, 'O Cortiço', '1890');
      expect(find.text('New book'), findsOneWidget);
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.byType(BookFormScreen), findsNothing);
      expect(find.byType(ListTile), findsNWidgets(3));
      expect(find.text('O Cortiço'), findsOneWidget);
    },
  );

  testWidgets(
    'the validator holds the form: with an invalid field, nothing goes to the API',
    (tester) async {
      await openBooks(tester, fakeCollection());
      await fillBookForm(tester, '', '');
      requests = 0;

      await tester.tap(find.text('Save'));
      await tester.pump();
      expect(find.text('Enter the title'), findsOneWidget);
      expect(find.text('Enter the year, digits only'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField).at(0), 'O Cortiço');
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'eighteen ninety',
      );
      await tester.tap(find.text('Save'));
      await tester.pump();
      expect(find.text('Enter the title'), findsNothing);
      expect(find.text('Enter the year, digits only'), findsOneWidget);
      expect(requests, 0);
      expect(find.byType(BookFormScreen), findsOneWidget);
    },
  );

  testWidgets(
    'duplicate title: the API refuses (409), and the form shows the message and stays open',
    (tester) async {
      await openBooks(tester, fakeCollection());

      await fillBookForm(tester, 'Dom Casmurro', '1899');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(
        find.text('A book titled Dom Casmurro already exists'),
        findsOneWidget,
      );
      expect(find.byType(BookFormScreen), findsOneWidget);
    },
  );

  testWidgets(
    'edit: the form comes filled in, and saving returns to the updated list',
    (tester) async {
      await openBooks(tester, fakeCollection());
      await tester.tap(find.text('Dom Casmurro'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      expect(find.text('Edit book'), findsOneWidget);
      expect(
        find.widgetWithText(TextFormField, 'Dom Casmurro'),
        findsOneWidget,
      );
      expect(find.widgetWithText(TextFormField, '1899'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField).at(1), '1900');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.byType(BookFormScreen), findsNothing);
      expect(find.byType(BookScreen), findsNothing);
      expect(find.text('1900'), findsOneWidget);
      expect(find.text('1899'), findsNothing);
    },
  );

  testWidgets(
    'delete asks first: Cancel keeps the book; Delete removes it from the list',
    (tester) async {
      await openBooks(tester, fakeCollection());
      await tester.tap(find.text('Dom Casmurro'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Delete Dom Casmurro?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(BookScreen), findsOneWidget);

      await deleteAnswering(tester, 'Delete');

      expect(find.byType(BookScreen), findsNothing);
      expect(find.text('Dom Casmurro'), findsNothing);
      expect(find.byType(ListTile), findsOneWidget);
    },
  );

  testWidgets(
    'the API refuses to delete a checked-out book (409): the detail shows the message',
    (tester) async {
      await openBooks(tester, fakeCollection());
      await tester.tap(find.text('Vidas Secas'));
      await tester.pumpAndSettle();

      await deleteAnswering(tester, 'Delete');

      expect(find.text('Book 2 is checked out'), findsOneWidget);
      expect(find.byType(BookScreen), findsOneWidget);
    },
  );

  // Search and notices.
  testWidgets('search asks the API only for books with the text in the title', (
    tester,
  ) async {
    await openBooks(tester, fakeCollection());

    await search(tester, 'casm');

    expect(lastUri!.queryParameters['title'], 'casm');
    expect(find.text('Dom Casmurro'), findsOneWidget);
    expect(find.text('Vidas Secas'), findsNothing);
    expect(find.byType(ListTile), findsOneWidget);
  });

  testWidgets('a search with no results says what was searched', (
    tester,
  ) async {
    await openBooks(tester, fakeCollection());

    await search(tester, 'xyz');

    expect(find.text('No books with "xyz" in the title.'), findsOneWidget);
    expect(find.byType(ListTile), findsNothing);
  });

  testWidgets('an empty search brings back the whole list, without ?title=', (
    tester,
  ) async {
    await openBooks(tester, fakeCollection());
    await search(tester, 'casm');

    await search(tester, '');

    expect(lastUri!.hasQuery, isFalse);
    expect(find.byType(ListTile), findsNWidgets(2));
  });

  testWidgets('after saving, the list requests again with the same search', (
    tester,
  ) async {
    await openBooks(tester, fakeCollection());
    await search(tester, 'casm');

    await fillBookForm(tester, 'Casmurro Again', '1900');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.byType(ListTile), findsNWidgets(2));
    expect(find.text('Vidas Secas'), findsNothing);
  });

  // The available filter and the x that clears the search.
  testWidgets('the Available only filter asks the API for ?available=true', (
    tester,
  ) async {
    await openBooks(tester, fakeCollection());

    await tester.tap(find.text('Available only'));
    await tester.pumpAndSettle();

    expect(lastUri!.queryParameters['available'], 'true');
    expect(find.text('Dom Casmurro'), findsOneWidget);
    expect(find.text('Vidas Secas'), findsNothing);
  });

  testWidgets('turning the filter off brings back the whole list', (
    tester,
  ) async {
    await openBooks(tester, fakeCollection());
    await tester.tap(find.text('Available only'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Available only'));
    await tester.pumpAndSettle();

    expect(lastUri!.hasQuery, isFalse);
    expect(find.byType(ListTile), findsNWidgets(2));
  });

  testWidgets('search and filter go together: ?title=...&available=true', (
    tester,
  ) async {
    await openBooks(tester, fakeCollection());
    await search(tester, 'secas');

    await tester.tap(find.text('Available only'));
    await tester.pumpAndSettle();

    expect(lastUri!.queryParameters, {'title': 'secas', 'available': 'true'});
    expect(find.text('No books with "secas" in the title.'), findsOneWidget);
  });

  testWidgets('the x clears the search and brings back the whole list', (
    tester,
  ) async {
    await openBooks(tester, fakeCollection());
    await search(tester, 'casm');

    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();

    expect(lastUri!.hasQuery, isFalse);
    expect(find.byType(ListTile), findsNWidgets(2));
    expect(find.text('casm'), findsNothing);
  });

  testWidgets(
    'saving shows the green notice: Book saved, already in the list',
    (tester) async {
      await openBooks(tester, fakeCollection());

      await fillBookForm(tester, 'O Cortiço', '1890');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.byType(BookFormScreen), findsNothing);
      expect(find.widgetWithText(SnackBar, 'Book saved'), findsOneWidget);
    },
  );

  testWidgets(
    'an API refusal shows the red notice, and the message stays on the form',
    (tester) async {
      await openBooks(tester, fakeCollection());

      await fillBookForm(tester, 'Dom Casmurro', '1899');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.widgetWithText(SnackBar, 'Could not save'), findsOneWidget);
      expect(
        find.text('A book titled Dom Casmurro already exists'),
        findsOneWidget,
      );
      expect(find.byType(BookFormScreen), findsOneWidget);
    },
  );

  testWidgets(
    'deleting shows the notice: Book deleted; a checked-out book, Could not delete',
    (tester) async {
      await openBooks(tester, fakeCollection());
      await tester.tap(find.text('Dom Casmurro'));
      await tester.pumpAndSettle();
      await deleteAnswering(tester, 'Delete');
      expect(find.widgetWithText(SnackBar, 'Book deleted'), findsOneWidget);

      await tester.tap(find.text('Vidas Secas'));
      await tester.pumpAndSettle();
      await deleteAnswering(tester, 'Delete');
      expect(find.widgetWithText(SnackBar, 'Could not delete'), findsOneWidget);
      expect(find.text('Book 2 is checked out'), findsOneWidget);
    },
  );

  testWidgets(
    'after a reload on the form (first route on the stack), it shows the list',
    (tester) async {
      await openBooks(tester, fakeCollection());

      Navigator.of(
        tester.element(find.byType(BooksScreen)),
      ).pushNamedAndRemoveUntil(AppRoutes.bookForm, (route) => false);
      await tester.pumpAndSettle();

      expect(find.byType(BookFormScreen), findsOneWidget);
      expect(find.text('New book'), findsNothing);
      expect(find.text('Dom Casmurro'), findsOneWidget);
    },
  );
}
