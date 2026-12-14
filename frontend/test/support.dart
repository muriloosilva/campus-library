import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:campus_library/main.dart';
import 'package:campus_library/repositories/book_repository.dart';
import 'package:campus_library/repositories/user_repository.dart';
import 'package:campus_library/services/book_service.dart';
import 'package:campus_library/services/session_service.dart';

// Number of requests the fake APIs received, so tests can assert on it.
int requests = 0;

// The last URL the fake book collection received (search and filter tests).
Uri? lastUri;

// A fake users API with an in-memory account table. Ana already has an
// account (password 'secret123'); the token of each account is 'token-for-'
// plus its email. `saved` is what the fake device had stored from the last run.
SessionService fakeSession({Map<String, Object> saved = const {}}) {
  SharedPreferences.setMockInitialValues(saved);
  final accounts = {
    'ana@example.com': {'name': 'Ana', 'password': 'secret123'},
  };
  final client = MockClient((request) async {
    requests++;
    if (request.url.path == '/users' && request.method == 'POST') {
      final data = jsonDecode(request.body);
      if (accounts.containsKey(data['email'])) {
        return http.Response(
          '{"detail": "An account with email ${data['email']} already exists"}',
          409,
        );
      }
      if (data['password'].length < 6) {
        return http.Response(
          jsonEncode({
            'detail': [
              {
                'loc': ['body', 'password'],
                'msg': 'String should have at least 6 characters',
              },
            ],
          }),
          422,
        );
      }
      accounts[data['email']] = {
        'name': data['name'],
        'password': data['password'],
      };
      return http.Response(
        jsonEncode({'id': 2, 'name': data['name'], 'email': data['email']}),
        201,
      );
    }
    if (request.url.path == '/users/login') {
      final email = request.bodyFields['username'];
      if (accounts[email]?['password'] == request.bodyFields['password']) {
        return http.Response(
          jsonEncode({
            'access_token': 'token-for-$email',
            'token_type': 'bearer',
          }),
          200,
        );
      }
      return http.Response('{"detail": "Incorrect email or password"}', 401);
    }
    if (request.url.path == '/users/me') {
      final email = (request.headers['Authorization'] ?? '').replaceFirst(
        'Bearer token-for-',
        '',
      );
      if (accounts.containsKey(email)) {
        return http.Response(
          jsonEncode({
            'id': 1,
            'name': accounts[email]!['name'],
            'email': email,
          }),
          200,
        );
      }
    }
    return http.Response('{"detail": "Invalid or expired token"}', 401);
  });
  return SessionService(UserRepository(client: client));
}

const twoBooks = [
  {'id': 1, 'title': 'Dom Casmurro', 'year': 1899, 'available': true},
  {'id': 2, 'title': 'Vidas Secas', 'year': 1938, 'available': false},
];

// A fake books API: GET /books answers with this status and body; without the
// token header it answers 401. GET /books/{id} looks in twoBooks; else 404.
http.Client fakeBooksApi(int status, Object body) {
  return MockClient((request) async {
    requests++;
    if (request.headers['Authorization'] == null) {
      return http.Response('{"detail": "Not authenticated"}', 401);
    }
    final id = int.tryParse(request.url.pathSegments.last); // null on /books
    if (id != null) {
      for (final book in twoBooks) {
        if (book['id'] == id) {
          return http.Response(jsonEncode(book), 200);
        }
      }
      return http.Response('{"detail": "Book $id not found"}', 404);
    }
    return http.Response(jsonEncode(body), status);
  });
}

// A fake collection that stores what it receives and refuses like the real
// API: duplicate title (409) and deleting a checked-out book (409). It
// supports ?title= and ?available=true, and starts with the two books.
http.Client fakeCollection() {
  final List<Map<String, dynamic>> books = [
    {'id': 1, 'title': 'Dom Casmurro', 'year': 1899, 'available': true},
    {'id': 2, 'title': 'Vidas Secas', 'year': 1938, 'available': false},
  ];
  return MockClient((request) async {
    requests++;
    lastUri = request.url;
    final id = int.tryParse(request.url.pathSegments.last); // null on /books
    if (request.method == 'POST' || request.method == 'PATCH') {
      final data = jsonDecode(request.body);
      for (final book in books) {
        if (book['title'] == data['title'] && book['id'] != id) {
          return http.Response(
            '{"detail": "A book titled ${data['title']} already exists"}',
            409,
          );
        }
      }
      if (request.method == 'POST') {
        final created = {
          'id': 3,
          'title': data['title'],
          'year': data['year'],
          'available': true,
        };
        books.add(created);
        return http.Response(jsonEncode(created), 201);
      }
    }
    if (id == null) {
      final search = (request.url.queryParameters['title'] ?? '').toLowerCase();
      final availableOnly = request.url.queryParameters['available'] == 'true';
      final found = [
        for (final book in books)
          if ('${book['title']}'.toLowerCase().contains(search) &&
              (!availableOnly || book['available'] == true))
            book,
      ];
      return http.Response(jsonEncode(found), 200);
    }
    for (final book in books) {
      if (book['id'] == id) {
        if (request.method == 'DELETE') {
          if (book['available'] == false) {
            return http.Response('{"detail": "Book $id is checked out"}', 409);
          }
          books.remove(book);
          return http.Response('', 204);
        }
        if (request.method == 'PATCH') {
          book.addAll(jsonDecode(request.body));
        }
        return http.Response(jsonEncode(book), 200);
      }
    }
    return http.Response('{"detail": "Book $id not found"}', 404);
  });
}

// The real app with fake services on top, as main.dart builds it. Without a
// books API, the fake one answers an empty list.
Widget fakeApp(SessionService session, {http.Client? books}) {
  final repository = BookRepository(client: books ?? fakeBooksApi(200, []));
  return MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: session),
      Provider.value(value: BookService(repository, session)),
    ],
    child: const CampusLibraryApp(),
  );
}

Future<void> fillAndLogin(WidgetTester tester, String password) async {
  await tester.enterText(find.byType(TextField).at(0), 'ana@example.com');
  await tester.enterText(find.byType(TextField).at(1), password);
  await tester.tap(find.widgetWithText(ElevatedButton, 'Log in'));
  await tester.pumpAndSettle();
}

Future<void> openMenu(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.menu));
  await tester.pumpAndSettle();
}

// Opens sign-up from the login link and fills the three fields.
Future<void> fillAndSignUp(
  WidgetTester tester,
  String email,
  String password,
) async {
  await tester.tap(find.text('Create an account'));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField).at(0), 'Bia');
  await tester.enterText(find.byType(TextField).at(1), email);
  await tester.enterText(find.byType(TextField).at(2), password);
  await tester.tap(find.widgetWithText(ElevatedButton, 'Sign up'));
  await tester.pumpAndSettle();
}

// On the open list: taps + and fills the form with a title and a year.
Future<void> fillBookForm(
  WidgetTester tester,
  String title,
  String year,
) async {
  await tester.tap(find.byTooltip('New book'));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextFormField).at(0), title);
  await tester.enterText(find.byType(TextFormField).at(1), year);
}

// On the open detail: taps Delete and answers the dialog with this button.
Future<void> deleteAnswering(WidgetTester tester, String answer) async {
  await tester.tap(find.text('Delete'));
  await tester.pumpAndSettle();
  await tester.tap(
    find.descendant(of: find.byType(AlertDialog), matching: find.text(answer)),
  );
  await tester.pumpAndSettle();
}

// On the open list: types in the search field and presses Enter.
Future<void> search(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField).first, text);
  await tester.testTextInput.receiveAction(TextInputAction.search);
  await tester.pumpAndSettle();
}

// Ana is already logged in (session restored, as main does) and taps View books.
Future<void> openBooks(WidgetTester tester, http.Client books) async {
  final session = fakeSession(saved: {'token': 'token-for-ana@example.com'});
  await session.restore();
  await tester.pumpWidget(fakeApp(session, books: books));
  await tester.tap(find.text('View books'));
  await tester.pumpAndSettle();
}

// The token the fake device has stored (or null).
Future<String?> savedToken() async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getString('token');
}

// Matches a sign-up refused with this message.
Matcher signUpRefusedWith(String message) {
  return throwsA(
    isA<SignUpError>().having((e) => e.message, 'message', message),
  );
}
