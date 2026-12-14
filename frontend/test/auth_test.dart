import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:campus_library/routes.dart';
import 'package:campus_library/screens/books_screen.dart';
import 'package:campus_library/screens/home_screen.dart';
import 'package:campus_library/screens/login_screen.dart';
import 'package:campus_library/screens/profile_screen.dart';
import 'package:campus_library/screens/sign_up_screen.dart';
import 'package:campus_library/services/session_service.dart';

import 'support.dart';

void main() {
  testWidgets('the login screen has email, password and the Log in button', (
    tester,
  ) async {
    await tester.pumpWidget(fakeApp(fakeSession()));

    expect(find.byType(TextField), findsNWidgets(2));
    expect(find.widgetWithText(ElevatedButton, 'Log in'), findsOneWidget);
    expect(find.text('Create an account'), findsOneWidget);
  });

  testWidgets('the sign-up screen has name, email and password', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: SignUpScreen()));

    expect(find.byType(TextField), findsNWidgets(3));
    expect(find.widgetWithText(ElevatedButton, 'Sign up'), findsOneWidget);
  });

  testWidgets(
    'with the right password, the /home route opens the home screen',
    (tester) async {
      await tester.pumpWidget(fakeApp(fakeSession()));

      await fillAndLogin(tester, 'secret123');

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.text('Hello, Ana!'), findsOneWidget);
      expect(find.byType(LoginScreen), findsNothing);
    },
  );

  testWidgets(
    'with the wrong password, it stays on login and shows the error',
    (tester) async {
      await tester.pumpWidget(fakeApp(fakeSession()));

      await fillAndLogin(tester, 'wrong-password');

      expect(find.text('Incorrect email or password'), findsOneWidget);
      expect(find.byType(LoginScreen), findsOneWidget);
    },
  );

  testWidgets('the Create an account link opens sign-up by route name', (
    tester,
  ) async {
    await tester.pumpWidget(fakeApp(fakeSession()));

    await tester.tap(find.text('Create an account'));
    await tester.pumpAndSettle();

    expect(find.byType(SignUpScreen), findsOneWidget);
  });

  testWidgets('signing up creates the account and opens the home screen', (
    tester,
  ) async {
    await tester.pumpWidget(fakeApp(fakeSession()));

    await fillAndSignUp(tester, 'bia@example.com', 'secret456');

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('Hello, Bia!'), findsOneWidget);
    expect(find.byType(SignUpScreen), findsNothing);
  });

  testWidgets(
    'duplicate email: the screen shows the error and stays on sign-up',
    (tester) async {
      await tester.pumpWidget(fakeApp(fakeSession()));

      await fillAndSignUp(tester, 'ana@example.com', 'secret456');

      expect(
        find.text('An account with this email already exists'),
        findsOneWidget,
      );
      expect(find.byType(SignUpScreen), findsOneWidget);
      expect(find.byType(HomeScreen), findsNothing);
    },
  );

  testWidgets('the I already have an account link goes to login', (
    tester,
  ) async {
    await tester.pumpWidget(fakeApp(fakeSession()));
    await tester.tap(find.text('Create an account'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('I already have an account'));
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(SignUpScreen), findsNothing);
  });

  testWidgets('the guard: without a session, the /home route shows login', (
    tester,
  ) async {
    await tester.pumpWidget(fakeApp(fakeSession()));

    Navigator.of(
      tester.element(find.byType(LoginScreen)),
    ).pushNamed(AppRoutes.home);
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsNothing);
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets(
    'the menu shows the name without receiving anything in its constructor',
    (tester) async {
      await tester.pumpWidget(fakeApp(fakeSession()));
      await fillAndLogin(tester, 'secret123');

      await openMenu(tester);
      final menu = find.byType(Drawer);
      expect(
        find.descendant(of: menu, matching: find.text('Ana')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: menu, matching: find.text('ana@example.com')),
        findsOneWidget,
      );

      await tester.tap(
        find.descendant(of: menu, matching: find.text('Profile')),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ProfileScreen), findsOneWidget);
      await openMenu(tester);
      expect(
        find.descendant(of: find.byType(Drawer), matching: find.text('Ana')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'logging out returns to login, clears the stack and erases the session',
    (tester) async {
      final session = fakeSession();
      await tester.pumpWidget(fakeApp(session));
      await fillAndLogin(tester, 'secret123');
      await tester.tap(find.text('View books'));
      await tester.pumpAndSettle();
      expect(find.byType(BooksScreen), findsOneWidget);
      expect(await savedToken(), 'token-for-ana@example.com');

      await openMenu(tester);
      await tester.tap(find.text('Log out'));
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(BooksScreen), findsNothing);
      expect(
        Navigator.of(tester.element(find.byType(LoginScreen))).canPop(),
        isFalse,
      );
      expect(session.isLoggedIn, isFalse);
      expect(await savedToken(), isNull);
    },
  );

  testWidgets(
    'with a restored session, the app opens straight on the home screen',
    (tester) async {
      final session = fakeSession(
        saved: {'token': 'token-for-ana@example.com'},
      );
      await session.restore();

      await tester.pumpWidget(fakeApp(session));

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.text('Hello, Ana!'), findsOneWidget);
      expect(find.byType(LoginScreen), findsNothing);
    },
  );

  testWidgets('watch rebuilds the screen when the service notifies', (
    tester,
  ) async {
    final session = fakeSession();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: session,
        child: MaterialApp(
          home: Builder(
            builder: (context) {
              final name = context.watch<SessionService>().user?.name;
              return Text(name ?? 'nobody');
            },
          ),
        ),
      ),
    );
    expect(find.text('nobody'), findsOneWidget);

    await session.login('ana@example.com', 'secret123');
    await tester.pump();

    expect(find.text('Ana'), findsOneWidget);
  });
}
