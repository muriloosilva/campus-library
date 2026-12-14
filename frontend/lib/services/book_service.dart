import '../models/book.dart';
import '../repositories/api.dart';
import '../repositories/book_repository.dart';
import 'session_service.dart';

// A failed book operation, with the message the screen shows.
class BookError implements Exception {
  BookError(this.message);

  final String message;

  @override
  String toString() => message;
}

// Stateless: each screen keeps its own loading, error and list state.
class BookService {
  BookService(this.repository, this.session);

  final BookRepository repository;
  final SessionService session;

  Future<List<Book>> list({String search = '', bool availableOnly = false}) {
    return _call(
      (token) =>
          repository.list(token, search: search, availableOnly: availableOnly),
    );
  }

  Future<Book> get(int id) => _call((token) => repository.get(token, id));

  Future<Book> create(String title, int year) {
    return _call((token) => repository.create(token, title, year));
  }

  Future<Book> update(int id, String title, int year) {
    return _call((token) => repository.update(token, id, title, year));
  }

  Future<void> delete(int id) => _call((token) => repository.delete(token, id));

  // Runs a repository call with the session token and turns failures into BookError.
  Future<T> _call<T>(Future<T> Function(String token) request) async {
    try {
      // The route guard only opens book screens with a session: never null here.
      return await request(session.token!);
    } on ApiException catch (e) {
      throw BookError(e.message);
    } on Exception {
      // Network failure. A bug in our own code is not an Exception and passes through.
      throw BookError('Could not reach the API. Is it running?');
    }
  }
}
