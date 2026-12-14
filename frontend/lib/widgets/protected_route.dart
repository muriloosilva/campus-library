import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../screens/login_screen.dart';
import '../services/session_service.dart';

// Shows the screen when logged in, the login screen otherwise.
class ProtectedRoute extends StatelessWidget {
  const ProtectedRoute({super.key, required this.screen});

  final Widget screen;

  @override
  Widget build(BuildContext context) {
    final isLoggedIn = context.watch<SessionService>().isLoggedIn;
    return isLoggedIn ? screen : const LoginScreen();
  }
}
