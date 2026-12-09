import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:abdi/main.dart';

void main() {
  testWidgets('Firebase startup error shows setup guidance', (tester) async {
    await tester.pumpWidget(
      const UniversityApp(
        firebaseStartupError:
            'Chrome needs Firebase Web app options. Register a Web app.',
      ),
    );

    expect(find.text('Firebase setup required'), findsOneWidget);
    expect(
      find.textContaining('Chrome needs Firebase Web app options'),
      findsOneWidget,
    );
    expect(find.textContaining('register a Web app'), findsOneWidget);
  });

  testWidgets('login validates required email and password', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));

    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('Enter your email address.'), findsOneWidget);
    expect(find.text('Enter your password.'), findsOneWidget);
  });

  testWidgets('login links to reset password screen', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));

    await tester.tap(find.text('Forgot password?'));
    await tester.pumpAndSettle();

    expect(find.text('Reset your password'), findsOneWidget);
    expect(find.byKey(const Key('reset-email')), findsOneWidget);
  });

  testWidgets('registration checks matching passwords', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: RegistrationScreen()));

    expect(find.text('Registered students'), findsNothing);
    expect(find.text('Your profile'), findsNothing);
    await tester.enterText(find.byKey(const Key('register-name')), 'Amina Ali');
    await tester.enterText(
      find.byKey(const Key('register-email')),
      'amina@example.edu',
    );
    await tester.enterText(
      find.byKey(const Key('register-password')),
      'password123',
    );
    await tester.enterText(
      find.byKey(const Key('register-confirm-password')),
      'different123',
    );
    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Register'));
    await tester.tap(find.widgetWithText(FilledButton, 'Register'));
    await tester.pumpAndSettle();

    expect(find.text('Passwords do not match.'), findsOneWidget);
  });
}
