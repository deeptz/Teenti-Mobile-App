import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:teenti_app/main.dart';
import 'package:teenti_app/screens/check_email_screen.dart';
import 'package:teenti_app/screens/package_screen.dart';
import 'package:teenti_app/screens/sign_in_screen.dart';
import 'package:teenti_app/screens/sign_up_screen.dart';
import 'package:teenti_app/services/app_state.dart';

const sentMessage = 'We sent a link to neema@example.com.';
const notConfirmed = 'Please confirm your email first.';

late bool live; // the server has the sign-up endpoints
late bool confirmed;
late String signUpAnswer; // ok, lost, in_use
late String loginAnswer; // ok, wrong
late List<Map<String, dynamic>> signUps;
late int resends;

http.Response reply(Object data, [int status = 200]) =>
    http.Response(jsonEncode({'data': data}), status);
http.Response fail(int status, String code, String message) => http.Response(
    jsonEncode({
      'error': {'code': code, 'message': message}
    }),
    status);

Future<http.Response> server(http.Request r) async {
  switch (r.url.path.replaceFirst('/api/mobile/v1', '')) {
    case '/packages':
      if (!live) return http.Response('<html>404</html>', 404);
      return reply([
        {
          'id': 'starter',
          'name': 'Starter',
          'price_per_month': 16500, // not the price in the guide
          'currency': 'TZS',
          'shops': 1,
          'logins': 2,
          'description': 'Sales, stock, reports and WhatsApp receipts',
        },
        {
          'id': 'business',
          'name': 'Business',
          'price_per_month': 35000,
          'currency': 'TZS',
          'shops': 3,
          'logins': 10,
          'description': 'Adds stock alerts, profit summaries and Excel/CSV',
        },
      ]);
    case '/auth/sign-up':
      signUps.add(jsonDecode(r.body) as Map<String, dynamic>);
      if (signUpAnswer == 'lost') throw http.ClientException('lost');
      if (signUpAnswer == 'in_use') {
        return fail(409, 'email_in_use', 'That email already has an account.');
      }
      return reply({
        'created': true,
        'email_confirmation_required': true,
        'message': sentMessage,
      }, 201);
    case '/auth/resend-confirmation':
      resends++;
      return reply({'sent': true, 'message': 'A new link was sent.'});
    case '/auth/login':
      if (loginAnswer == 'wrong') {
        return fail(401, 'invalid_credentials', 'Wrong email or password.');
      }
      if (!confirmed) return fail(403, 'email_not_verified', notConfirmed);
      return reply({
        'token': 'tmob_x',
        'user': {'id': 1, 'name': 'Neema', 'role': 'owner'},
        'permissions': ['sell'],
        'business': {'name': 'Mama Neema'},
        'package': {'id': 'starter', 'name': 'Starter', 'status': 'unpaid'},
        'shops': [
          {'id': 1, 'name': 'Main shop'}
        ],
      });
    case '/auth/logout':
      return reply({'signed_out': true});
  }
  return fail(402, 'package_unpaid', 'Not paid.');
}

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    http.runWithClient(() => appState, () => MockClient(server));
  });

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    live = true;
    confirmed = false;
    signUpAnswer = 'ok';
    loginAnswer = 'ok';
    signUps = [];
    resends = 0;
  });

  Future<void> tapText(WidgetTester t, String text) async {
    final f = find.text(text).last;
    await t.ensureVisible(f);
    await t.pumpAndSettle();
    await t.tap(f);
    await t.pumpAndSettle();
  }

  Future<void> open(WidgetTester t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    appState.starting = false;
    await t.pumpWidget(const TeentiApp());
    await t.pumpAndSettle();
    await tapText(t, 'Create a business account');
    expect(find.byType(SignUpScreen), findsOneWidget);
  }

  Future<void> submit(WidgetTester t) async {
    final f = find.widgetWithText(FilledButton, 'Create account');
    await t.ensureVisible(f);
    await t.pumpAndSettle();
    await t.tap(f);
    await t.pumpAndSettle();
  }

  Future<void> fill(WidgetTester t) async {
    final fields = find.descendant(
        of: find.byType(SignUpScreen), matching: find.byType(TextFormField));
    await t.enterText(fields.at(0), 'Mama Neema');
    await t.enterText(fields.at(1), 'Neema Juma');
    await t.enterText(fields.at(2), ' neema@example.com ');
    await t.enterText(fields.at(3), 'secret-password');
    await tapText(t, 'Starter');
    await t.ensureVisible(find.byType(CheckboxListTile));
    await t.pumpAndSettle();
    await t.tap(find.byType(Checkbox));
    await t.pumpAndSettle();
  }

  testWidgets('sign up, confirm the email, then the package screen', (t) async {
    await open(t);
    expect(find.text('TZS 16,500 per month'), findsOneWidget);
    expect(t.widget<Checkbox>(find.byType(Checkbox)).value, isFalse);

    await submit(t); // nothing filled in: nothing is sent
    expect(signUps, isEmpty);

    await fill(t);
    await submit(t);
    expect(signUps.single, {
      'business_name': 'Mama Neema',
      'name': 'Neema Juma',
      'email': 'neema@example.com',
      'password': 'secret-password',
      'package': 'starter',
      'accept_terms': true,
    });
    expect(find.text(sentMessage), findsOneWidget);

    await tapText(t, "I've confirmed my email");
    expect(find.text(notConfirmed), findsOneWidget);

    await tapText(t, 'Send the link again');
    expect(find.text('A new link was sent.'), findsOneWidget);
    await t.tap(find.textContaining('Send the link again'));
    await t.pump();
    expect(resends, 1); // off for a minute
    await t.pump(const Duration(seconds: 61));
    await tapText(t, 'Send the link again');
    expect(resends, 2);

    // "Wrong email?" goes back to the form as it was filled in.
    await tapText(t, 'Wrong email?');
    expect(find.byType(SignUpScreen), findsOneWidget);
    expect(find.text('Mama Neema'), findsOneWidget);
    await submit(t);

    confirmed = true;
    await tapText(t, "I've confirmed my email");
    expect(find.byType(CheckEmailScreen), findsNothing);
    expect(find.byType(PackageScreen), findsOneWidget);
    expect(find.text('Pay now'), findsOneWidget);
    final saved =
        await const FlutterSecureStorage().readAll();
    expect(saved.values, isNot(contains('secret-password')));

    await appState.signOut();
    await t.pumpAndSettle();
  });

  testWidgets('the Terms box is needed', (t) async {
    await open(t);
    await fill(t);
    await t.tap(find.byType(Checkbox));
    await submit(t);
    expect(signUps, isEmpty);
    expect(find.textContaining('Accept the Terms'), findsOneWidget);
  });

  testWidgets('no reply, then email_in_use: the first try worked', (t) async {
    await open(t);
    await fill(t);
    signUpAnswer = 'lost';
    await submit(t);
    expect(find.textContaining('No connection'), findsOneWidget);
    expect(signUps, hasLength(1));

    signUpAnswer = 'in_use';
    await submit(t);
    expect(find.byType(CheckEmailScreen), findsOneWidget);
  });

  testWidgets('email already in use: offers sign-in with that email',
      (t) async {
    await open(t);
    await fill(t);
    signUpAnswer = 'in_use';
    await submit(t);
    expect(find.text('That email already has an account.'), findsOneWidget);
    expect(find.text('Forgot password?'), findsOneWidget);
    await tapText(t, 'Sign in');
    expect(find.byType(SignUpScreen), findsNothing);
    expect(find.text('neema@example.com'), findsOneWidget);
  });

  testWidgets('signing in before confirming opens "Check your email"',
      (t) async {
    appState.starting = false;
    await t.pumpWidget(const TeentiApp());
    await t.enterText(find.byType(TextFormField).at(0), 'neema@example.com');
    await t.enterText(find.byType(TextFormField).at(1), 'secret-password');
    await t.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await t.pumpAndSettle();
    expect(find.byType(CheckEmailScreen), findsOneWidget);
    await tapText(t, 'Wrong email?');
    expect(find.byType(SignUpScreen), findsOneWidget);
  });

  testWidgets('server without sign-up yet: offers the website form', (t) async {
    live = false;
    await open(t);
    expect(find.text('Open the sign-up page'), findsOneWidget);
    await tapText(t, 'Back to sign in');
    expect(find.byType(SignUpScreen), findsNothing);
    expect(find.byType(SignInScreen), findsOneWidget);
  });

  testWidgets('the form fits a small phone in Kiswahili', (t) async {
    await open(t);
    t.view.physicalSize = const Size(320, 640);
    await tapText(t, 'Kiswahili');
    expect(find.text('Chagua kifurushi'), findsOneWidget);
    await tapText(t, 'English');
  });
}

