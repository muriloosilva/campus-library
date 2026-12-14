import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:campus_library/models/book.dart';
import 'package:campus_library/repositories/book_repository.dart';
import 'package:campus_library/services/book_service.dart';
import 'package:campus_library/services/session_service.dart';

import 'support.dart';

// Services and repositories tested on their own, with no screen.
void main() {
  test(
    'the service refuses empty fields without even calling the API',
    () async {
      final session = fakeSession();
      requests = 0;

      await expectLater(session.login('', ''), throwsA(isA<LoginError>()));
      await expectLater(
        session.signUp('', '', ''),
        signUpRefusedWith('Enter your name, email and password'),
      );
      expect(requests, 0);
      expect(session.isLoggedIn, isFalse);
    },
  );

  test('login and logout change the session and notify listeners', () async {
    final session = fakeSession();
    var notifications = 0;
    session.addListener(() => notifications++);

    await session.login('ana@example.com', 'secret123');
    expect(session.token, 'token-for-ana@example.com');
    expect(session.user?.name, 'Ana');
    expect(notifications, 1);

    await session.logout();
    expect(session.isLoggedIn, isFalse);
    expect(session.user, isNull);
    expect(notifications, 2);
  });

  test(
    'sign-up creates the account and logs in with it, the same way as login',
    () async {
      final session = fakeSession();

      await session.signUp('Bia', 'bia@example.com', 'secret456');

      expect(session.isLoggedIn, isTrue);
      expect(session.user?.name, 'Bia');
      expect(session.token, 'token-for-bia@example.com');
    },
  );

  test(
    'the service translates API refusals: duplicate email (409) and invalid field (422)',
    () async {
      final session = fakeSession();

      await expectLater(
        session.signUp('Ana', 'ana@example.com', 'secret123'),
        signUpRefusedWith('An account with this email already exists'),
      );
      await expectLater(
        session.signUp('Bia', 'bia@example.com', '123'),
        signUpRefusedWith('password: String should have at least 6 characters'),
      );
      expect(session.isLoggedIn, isFalse);
      expect(await savedToken(), isNull);
    },
  );

  test('login saves the token on the device', () async {
    final session = fakeSession();

    await session.login('ana@example.com', 'secret123');

    expect(await savedToken(), 'token-for-ana@example.com');
  });

  test('restore brings back the session for a saved token', () async {
    final session = fakeSession(saved: {'token': 'token-for-ana@example.com'});
    requests = 0;

    await session.restore();

    expect(session.isLoggedIn, isTrue);
    expect(session.user?.name, 'Ana');
    expect(requests, 1);
  });

  test('restore without a saved token does not call the API', () async {
    final session = fakeSession();
    requests = 0;

    await session.restore();

    expect(session.isLoggedIn, isFalse);
    expect(requests, 0);
  });

  test('restore erases a token the API no longer accepts', () async {
    final session = fakeSession(saved: {'token': 'expired-token'});

    await session.restore();

    expect(session.isLoggedIn, isFalse);
    expect(await savedToken(), isNull);
  });

  test('logout erases the token saved on the device', () async {
    final session = fakeSession(saved: {'token': 'token-for-ana@example.com'});
    await session.restore();
    expect(session.isLoggedIn, isTrue);

    await session.logout();

    expect(await savedToken(), isNull);
  });

  test(
    'the repository sends the token in the header and returns Book objects',
    () async {
      String? header;
      final client = MockClient((request) async {
        header = request.headers['Authorization'];
        return http.Response(jsonEncode(twoBooks), 200);
      });

      final books = await BookRepository(client: client).list('tk-123');

      expect(header, 'Bearer tk-123');
      expect(books, hasLength(2));
      expect(books.first, isA<Book>());
      expect(books.first.title, 'Dom Casmurro');
      expect(books.last.available, isFalse);
    },
  );

  test(
    'the repository fetches a single book by id, with the token: GET /books/2',
    () async {
      String? path;
      String? header;
      final client = MockClient((request) async {
        path = request.url.path;
        header = request.headers['Authorization'];
        return http.Response(jsonEncode(twoBooks.last), 200);
      });

      final book = await BookRepository(client: client).get('tk-123', 2);

      expect(path, '/books/2');
      expect(header, 'Bearer tk-123');
      expect(book.title, 'Vidas Secas');
    },
  );

  test(
    'the repository creates with POST: the book as JSON in the body, the token in the header',
    () async {
      late http.Request sent;
      final client = MockClient((request) async {
        sent = request;
        return http.Response(
          jsonEncode({
            'id': 3,
            'title': 'O Cortiço',
            'year': 1890,
            'available': true,
          }),
          201,
        );
      });

      final book = await BookRepository(
        client: client,
      ).create('tk-123', 'O Cortiço', 1890);

      expect(sent.method, 'POST');
      expect(sent.url.path, '/books');
      expect(sent.headers['Authorization'], 'Bearer tk-123');
      expect(sent.headers['Content-Type'], startsWith('application/json'));
      expect(jsonDecode(sent.body), {'title': 'O Cortiço', 'year': 1890});
      expect(book.id, 3);
    },
  );

  test(
    'the repository edits with PATCH and deletes with DELETE, at the book URL',
    () async {
      final done = <String>[];
      final client = MockClient((request) async {
        done.add('${request.method} ${request.url.path}');
        if (request.method == 'DELETE') {
          return http.Response('', 204);
        }
        return http.Response(jsonEncode(twoBooks.first), 200);
      });
      final repository = BookRepository(client: client);

      await repository.update('tk-123', 1, 'Dom Casmurro', 1900);
      await repository.delete('tk-123', 1);

      expect(done, ['PATCH /books/1', 'DELETE /books/1']);
    },
  );

  test(
    'the API 422 becomes the screen message: the field and the text, without Value error',
    () async {
      final session = fakeSession();
      await session.login('ana@example.com', 'secret123');
      final refusal = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'detail': [
              {
                'type': 'value_error',
                'loc': ['body', 'year'],
                'msg': 'Value error, the year must be between 1450 and 2100',
              },
            ],
          }),
          422,
        );
      });
      final service = BookService(BookRepository(client: refusal), session);

      await expectLater(
        service.create('O Cortiço', 1200),
        throwsA(
          isA<BookError>().having(
            (e) => '$e',
            'text',
            'year: the year must be between 1450 and 2100',
          ),
        ),
      );
    },
  );

  test(
    'the book service translates the refusal: the API message goes to the screen',
    () async {
      final session = fakeSession();
      await session.login('ana@example.com', 'secret123');
      final refusal = fakeBooksApi(401, {'detail': 'Invalid or expired token'});
      final service = BookService(BookRepository(client: refusal), session);

      await expectLater(
        service.list(),
        throwsA(
          isA<BookError>().having(
            (e) => '$e',
            'text',
            'Invalid or expired token',
          ),
        ),
      );
    },
  );
}
