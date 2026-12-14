import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'models/book.dart';
import 'repositories/book_repository.dart';
import 'repositories/token_repository.dart';
import 'repositories/user_repository.dart';
import 'routes.dart';
import 'screens/book_form_screen.dart';
import 'screens/book_screen.dart';
import 'screens/books_screen.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/sign_up_screen.dart';
import 'services/book_service.dart';
import 'services/session_service.dart';
import 'widgets/protected_route.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final session = SessionService(UserRepository(), tokens: TokenRepository());
  // Restore a saved session before the first frame, so the app opens signed in.
  await session.restore();
  final books = BookService(BookRepository(), session);
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: session),
        Provider.value(value: books),
      ],
      child: const CampusLibraryApp(),
    ),
  );
}

class CampusLibraryApp extends StatelessWidget {
  const CampusLibraryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Campus Library',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.indigo),
      initialRoute: AppRoutes.home,
      routes: {
        AppRoutes.login: (context) => const LoginScreen(),
        AppRoutes.signUp: (context) => const SignUpScreen(),
        AppRoutes.home: (context) => const ProtectedRoute(screen: HomeScreen()),
        AppRoutes.books: (context) =>
            const ProtectedRoute(screen: BooksScreen()),
        AppRoutes.book: (context) => ProtectedRoute(
          screen: BookScreen(
            id: ModalRoute.of(context)!.settings.arguments as int?,
          ),
        ),
        // No arguments: create a new book. With a Book: edit it.
        AppRoutes.bookForm: (context) => ProtectedRoute(
          screen: BookFormScreen(
            book: ModalRoute.of(context)!.settings.arguments as Book?,
          ),
        ),
        AppRoutes.profile: (context) =>
            const ProtectedRoute(screen: ProfileScreen()),
      },
    );
  }
}
