import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shebar_janala_app/core/network/api_result.dart';
import 'package:shebar_janala_app/core/providers.dart';
import 'package:shebar_janala_app/features/auth/application/auth_controller.dart';
import 'package:shebar_janala_app/features/auth/domain/auth_user.dart';
import 'package:shebar_janala_app/features/auth/presentation/login_screen.dart';
import 'package:shebar_janala_app/l10n/generated/app_localizations.dart';

class FakeAuth extends AuthController {
  FakeAuth(this.result);
  final ApiResult<AuthUser> result;

  @override
  Future<AuthUser?> build() async => null;

  @override
  Future<ApiResult<AuthUser>> login({required String phone, required String pin}) async => result;

  @override
  Future<ApiResult<AuthUser>> loginWithEmail(
      {required String email, required String password, required String language}) async {
    emailUsed = email;
    return result;
  }

  @override
  Future<ApiResult<AuthUser>?> signInWithGoogle({required String language}) async {
    googleLanguage = language;
    return result;
  }
}

String? googleLanguage;
String? emailUsed;

Widget host(ApiResult<AuthUser> result, Locale locale, {bool google = false}) => ProviderScope(
      overrides: [
        authControllerProvider.overrideWith(() => FakeAuth(result)),
        googleSignInEnabledProvider.overrideWithValue(google),
      ],
      child: MaterialApp(
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: const LoginScreen(),
      ),
    );

void main() {
  testWidgets('validates empty fields in Bangla', (tester) async {
    await tester.pumpWidget(host(const Err('PIN_INVALID', 'x'), const Locale('bn')));
    // Debug builds prefill the demo account; clear it to exercise validation.
    await tester.enterText(find.byType(TextFormField).at(0), '');
    await tester.tap(find.byType(FilledButton));
    await tester.pump();
    expect(find.text('এই ঘরটি পূরণ করতে হবে।'), findsOneWidget);
  });

  testWidgets('wrong credentials show the localised message and the request id', (tester) async {
    await tester.pumpWidget(host(const Err('PIN_INVALID', 'ignored', requestId: 'abc-123'), const Locale('en')));
    await tester.enterText(find.byType(TextFormField).at(0), '01712345678');
    await tester.enterText(find.byType(TextFormField).at(1), '0000');
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(find.text('Wrong mobile number or PIN.'), findsOneWidget);
    expect(find.text('Reference: abc-123'), findsOneWidget);
  });

  testWidgets('the PIN field is obscured', (tester) async {
    await tester.pumpWidget(host(const Err('X', 'x'), const Locale('en')));
    final pin = tester.widget<TextField>(find.byType(TextField).at(1));
    expect(pin.obscureText, isTrue);
  });

  testWidgets('typing an email turns the second box into a password', (tester) async {
    await tester.pumpWidget(host(const Err('CREDENTIALS_INVALID', 'x'), const Locale('en')));
    await tester.enterText(find.byType(TextFormField).at(0), 'rahima@example.com');
    await tester.pump();
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Forgot your password?'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(1), 'abc');
    await tester.tap(find.byType(FilledButton));
    await tester.pump();
    expect(find.text('Your password needs at least 6 characters.'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(1), 'abc123xyz');
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(emailUsed, 'rahima@example.com');
    expect(find.text('Wrong email or password.'), findsOneWidget);
  });

  testWidgets('anyone can create an account from the sign-in screen', (tester) async {
    await tester.pumpWidget(host(const Err('X', 'x'), const Locale('en')));
    expect(find.text('Create an account'), findsOneWidget);
    expect(find.text('Mobile number or email'), findsOneWidget);
  });

  testWidgets('the Google button is hidden in a build without a client ID', (tester) async {
    await tester.pumpWidget(host(const Err('X', 'x'), const Locale('en')));
    expect(find.text('Continue with Google'), findsNothing);
  });

  testWidgets('Google sign-in sends the screen language and shows a failure', (tester) async {
    await tester.pumpWidget(host(const Err('GOOGLE_SIGN_IN', 'x'), const Locale('en'), google: true));
    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();
    expect(googleLanguage, 'en');
    expect(find.text('Google sign-in did not work. Please try again.'), findsOneWidget);
  });
}
