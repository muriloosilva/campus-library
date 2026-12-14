import 'package:flutter/foundation.dart';

import '../models/user.dart';
import '../repositories/api.dart';
import '../repositories/token_repository.dart';
import '../repositories/user_repository.dart';

class LoginError implements Exception {
  LoginError(this.message);

  final String message;
}

class SignUpError implements Exception {
  SignUpError(this.message);

  final String message;
}

// Login, sign-up and who is signed in. Notifies listeners when the session changes.
class SessionService extends ChangeNotifier {
  SessionService(this.repository, {TokenRepository? tokens})
    : tokens = tokens ?? TokenRepository();

  final UserRepository repository;
  final TokenRepository tokens;
  String? token;
  User? user;

  bool get isLoggedIn => token != null;

  Future<void> login(String email, String password) async {
    if (email.isEmpty || password.isEmpty) {
      throw LoginError('Enter your email and password');
    }
    String? received;
    User? me;
    try {
      received = await repository.login(email, password);
      if (received != null) {
        me = await repository.me(received);
      }
    } catch (e) {
      throw LoginError('Could not reach the API. Is it running?');
    }
    if (received == null) {
      throw LoginError('Incorrect email or password');
    }
    token = received;
    user = me;
    await tokens.save(received);
    notifyListeners();
  }

  // Creates the account and signs in with it.
  Future<void> signUp(String name, String email, String password) async {
    if (name.isEmpty || email.isEmpty || password.isEmpty) {
      throw SignUpError('Enter your name, email and password');
    }
    try {
      await repository.signUp(name, email, password);
      await login(email, password);
    } on ApiException catch (e) {
      if (e.status == 409) {
        throw SignUpError('An account with this email already exists');
      }
      throw SignUpError(e.message);
    } on LoginError {
      throw SignUpError(
        'Account created, but login failed. Try the login page.',
      );
    } catch (e) {
      throw SignUpError('Could not reach the API. Is it running?');
    }
  }

  // Runs once before the first screen: brings back a saved token the API still accepts.
  Future<void> restore() async {
    final saved = await tokens.read();
    if (saved == null) {
      return;
    }
    try {
      user = await repository.me(saved);
      token = saved;
      notifyListeners();
    } on ApiException {
      // The API answered and rejected it: the token expired.
      await tokens.clear();
    } catch (e) {
      // The API did not answer: keep the token, so a reload restores the session.
    }
  }

  Future<void> logout() async {
    await tokens.clear();
    token = null;
    user = null;
    notifyListeners();
  }
}
