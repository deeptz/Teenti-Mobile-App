import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:teenti_app/main.dart';
import 'package:teenti_app/models/models.dart';
import 'package:teenti_app/screens/payment_sheet.dart';
import 'package:teenti_app/screens/package_screen.dart';
import 'package:teenti_app/screens/payment_wait_screen.dart';
import 'package:teenti_app/services/app_state.dart';
import 'package:teenti_app/widgets/package_widgets.dart';

const unpaidMessage = 'Server says the package is not paid.';

// What the fake server answers. Reset in setUp.
late String role;
late List<String> permissions;
late Map<String, dynamic>? package;
late bool paid;
late List<String> saleKeys;
late int paymentPolls;
late bool codes; // the server can send verification codes
late String email;
late List<Map<String, dynamic>> codeCalls; // what the app sent

Map<String, dynamic> pkg(String status, {int endsInDays = 30}) => {
      'id': 'business',
      'name': 'Business',
      'status': status,
      'ends_at': DateTime.now()
          .toUtc()
          .add(Duration(days: endsInDays))
          .toIso8601String(),
      'access_until': DateTime.now()
          .toUtc()
          .add(Duration(days: endsInDays + 30))
          .toIso8601String(),
    };

Map<String, dynamic> meJson() => {
      'user': {
        'id': 1,
        'name': 'Neema',
        'email': email,
        'role': role,
        'role_label': role,
      },
      'permissions': permissions,
      'business': {'name': 'Test Shop'},
      'package': package,
      'shops': [
        {'id': 1, 'name': 'Main Shop'}
      ],
      'payment_methods': [
        {'value': 'cash', 'label': 'Cash'}
      ],
      'mobile_money': {'enabled': false},
      if (codes) 'verification': ['email'],
    };

final productJson = {
  'id': 2,
  'name': 'Sukari 1kg',
  'unit': 'pcs',
  'selling_price': 3200,
  'stock': 10,
  'stock_status': 'in_stock',
};

Future<http.Response> server(http.Request r) async {
  http.Response ok(Object? data) =>
      http.Response(jsonEncode({'data': data}), 200);
  final path = r.url.path.replaceFirst('/api/mobile/v1', '');
  if (path == '/me') return ok(meJson());
  if (path == '/auth/login') return ok({'token': 'tmob_x', ...meJson()});
  if (path == '/auth/logout') return ok({'signed_out': true});
  if (path == '/sales') saleKeys.add(r.headers['Idempotency-Key'] ?? '');
  if (path == '/payments/pay_1') paymentPolls++;
  if (!paid) {
    return http.Response(
        jsonEncode({
          'error': {'code': 'package_unpaid', 'message': unpaidMessage}
        }),
        402);
  }
  if (path.startsWith('/me/verification')) {
    final body = jsonDecode(r.body) as Map<String, dynamic>;
    codeCalls.add({'path': path, ...body});
    if (path == '/me/verification') {
      return ok({'id': 'v1', 'sent_to': 'n***@example.com', 'resend_in': 60});
    }
    if (body['code'] != '123456') {
      return http.Response(
          jsonEncode({
            'error': {'code': 'invalid_code', 'message': 'Wrong code.'}
          }),
          422);
    }
    if (codeCalls.first['change'] == 'email') {
      email = codeCalls.first['value'] as String;
    }
    return ok({});
  }
  if (path == '/products') return ok([productJson]);
  if (path == '/sales/quote') {
    return ok({'items': [], 'subtotal': 3200, 'vat_total': 0, 'total': 3200});
  }
  if (path == '/payments/pay_1') {
    return ok({'id': 'pay_1', 'status': 'pending', 'amount': 3200});
  }
  if (path == '/payments') return ok([]);
  return http.Response(
      jsonEncode({
        'error': {'code': 'server_error', 'message': 'Not in the fake server.'}
      }),
      500);
}

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    // The app's own client is made on first use: make it here, with the fake.
    http.runWithClient(() => appState, () => MockClient(server));
  });

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    role = 'owner';
    permissions = ['sell', 'sales.view', 'collections.view'];
    package = pkg('active');
    paid = true;
    saleKeys = [];
    paymentPolls = 0;
    codes = false;
    email = 'neema@example.com';
    codeCalls = [];
  });

  Future<void> start(WidgetTester t) async {
    appState.starting = false;
    await t.pumpWidget(const TeentiApp());
    await appState.signIn('neema@example.com', 'secret');
    await t.pumpAndSettle();
  }

  Future<void> openProfile(WidgetTester t) async {
    await t.tap(find.byTooltip('Profile'));
    await t.pumpAndSettle();
  }

  Future<void> finish(WidgetTester t) async {
    await appState.signOut();
    await t.pumpAndSettle();
    await t.pumpWidget(const SizedBox());
  }

  group('warnings', () {
    final now = DateTime.utc(2027, 1, 10);
    TeentiPackage p(String status, {String? ends = '2027-01-28T09:00:00Z'}) =>
        TeentiPackage.fromJson({
          'status': status,
          'ends_at': ends,
          'access_until': '2027-02-27T09:00:00Z',
        });

    test('active: only in the last 7 days', () {
      expect(packageWarning(p('active'), now), isNull);
      expect(packageWarning(p('active'), DateTime.utc(2027, 1, 22)),
          'Your package is due on 28 Jan 2027.');
    });
    test('free and grace', () {
      expect(packageWarning(p('free'), now), contains('until 28 Jan 2027'));
      expect(packageWarning(p('grace'), now),
          'Your package was due on 28 Jan 2027. Renew before 27 Feb 2027.');
    });
    test('an unknown status is like active', () {
      expect(p('something_new').isBlocked, isFalse);
      expect(packageWarning(p('something_new'), now), isNull);
    });
    test('dates are in Tanzania time', () {
      expect(packageWarning(p('free', ends: '2027-01-28T22:00:00Z'), now),
          contains('29 Jan 2027'));
    });
  });

  testWidgets('owner sees Pay now; Try again opens the app after paying',
      (t) async {
    package = pkg('ended', endsInDays: -31);
    paid = false;
    await start(t);
    expect(find.byType(PackageScreen), findsOneWidget);
    expect(find.text(unpaidMessage), findsOneWidget);
    expect(find.text('Pay now'), findsOneWidget);
    expect(find.text('Open Collections'), findsOneWidget);

    // The phone's back button doesn't get past it.
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.byType(PackageScreen), findsOneWidget);

    await t.tap(find.text('Try again'));
    await t.pumpAndSettle();
    expect(find.text('The package is still not paid.'), findsOneWidget);

    package = pkg('active');
    paid = true;
    await t.tap(find.text('Try again'));
    await t.pumpAndSettle();
    expect(find.byType(PackageScreen), findsNothing);
    expect(appState.client.token, 'tmob_x');
    expect(find.text('Sukari 1kg'), findsOneWidget);
    await finish(t);
  });

  testWidgets('staff get no Pay now, and unpaid has no Collections', (t) async {
    role = 'manager';
    package = pkg('unpaid');
    paid = false;
    await start(t);
    expect(find.byType(PackageScreen), findsOneWidget);
    expect(find.text('Pay now'), findsNothing);
    expect(find.text('Open Collections'), findsNothing);
    await t.tap(find.text('Sign out'));
    await t.pumpAndSettle();
    expect(find.byType(PackageScreen), findsNothing);
    expect(appState.signedIn, isFalse);
    await finish(t);
  });

  testWidgets('grace: pop-up and bar for the owner only', (t) async {
    package = pkg('grace', endsInDays: -3);
    await start(t);
    expect(find.byType(AlertDialog), findsOneWidget);
    await t.tap(find.text('Later'));
    await t.pumpAndSettle();
    expect(find.textContaining('Your package was due on'), findsOneWidget);
    await finish(t);

    role = 'manager';
    await start(t);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.textContaining('Your package was due on'), findsNothing);
    await finish(t);
  });

  // Where the bar shows, tab by tab. The titles are checked on the way.
  for (final (name, status, days, till, elsewhere) in [
    ('free, early', 'free', 20, false, false),
    ('free, last week', 'free', 3, false, true),
    ('paid, last week', 'active', 3, false, true),
    ('overdue', 'grace', -3, true, true),
  ]) {
    testWidgets('bar and titles: $name', (t) async {
      package = pkg(status, endsInDays: days);
      permissions = ['sell', 'reports.view', 'sales.view'];
      await start(t);
      if (find.text('Later').evaluate().isNotEmpty) {
        await t.tap(find.text('Later'));
        await t.pumpAndSettle();
      }
      Finder title(String text) =>
          find.descendant(of: find.byType(AppBar), matching: find.text(text));
      Finder bar() => find.descendant(
          of: find.byType(PackageBar), matching: find.text('Pay now'));

      expect(title('teenti'), findsOneWidget);
      expect(bar(), till ? findsOneWidget : findsNothing);
      for (final (tab, icon, shown) in [
        ('Dashboard', Icons.insights_rounded, elsewhere),
        ('Sales', Icons.receipt_long_rounded, till),
      ]) {
        await t.tap(find.descendant(
            of: find.byType(NavigationBar), matching: find.byIcon(icon)));
        await t.pumpAndSettle();
        expect(title(tab), findsOneWidget);
        expect(title('teenti'), findsNothing);
        expect(bar(), shown ? findsOneWidget : findsNothing, reason: tab);
      }
      await openProfile(t);
      expect(title('Profile'), findsOneWidget);
      expect(bar(), elsewhere ? findsOneWidget : findsNothing);
      await finish(t);
    });
  }

  testWidgets('the profile page has what the tabs leave out', (t) async {
    permissions = [
      'sell',
      'reports.view',
      'sales.view',
      'products.edit',
      'collections.view',
      'customers.view',
    ];
    await start(t);
    Finder title(String text) =>
        find.descendant(of: find.byType(AppBar), matching: find.text(text));

    expect(find.byType(NavigationDestination), findsNWidgets(5));
    expect(find.text('Collections'), findsOneWidget);
    expect(find.text('Customers'), findsNothing);
    await openProfile(t);
    for (final name in [
      'Subscription',
      'Change password',
      'Sign out',
      'Test Shop',
      'Customers',
    ]) {
      expect(find.text(name), findsOneWidget, reason: name);
    }
    expect(find.text('Collections'), findsNothing);

    await t.ensureVisible(find.text('Customers'));
    await t.pumpAndSettle();
    await t.tap(find.text('Customers'));
    await t.pumpAndSettle();
    expect(title('Customers'), findsOneWidget);
    await t.tap(find.byType(BackButton));
    await t.pumpAndSettle();
    expect(title('Profile'), findsOneWidget);
    await t.binding.handlePopRoute(); // the phone's own Back
    await t.pumpAndSettle();
    expect(title('teenti'), findsOneWidget);
    await finish(t);
  });

  testWidgets('one tab or none: no tab bar, the profile still opens',
      (t) async {
    role = 'staff';
    permissions = ['sell'];
    await start(t);
    expect(find.byType(NavigationBar), findsNothing);
    await openProfile(t);
    expect(find.text('Sign out'), findsOneWidget);
    await finish(t);

    permissions = [];
    await start(t);
    expect(find.text('Sign out'), findsOneWidget);
    await finish(t);
  });

  testWidgets('without codes the profile keeps the old password form',
      (t) async {
    await start(t);
    await openProfile(t);
    await t.tap(find.text('Neema'));
    await t.pumpAndSettle();
    expect(find.text('My details'), findsNothing);
    await t.tap(find.text('Change password'));
    await t.pumpAndSettle();
    expect(find.text('Save'), findsOneWidget);
    expect(find.text('Send code'), findsNothing);
    await finish(t);
  });

  testWidgets('a new email needs the password and the code', (t) async {
    codes = true;
    await start(t);
    await openProfile(t);
    await t.tap(find.text('Neema'));
    await t.pumpAndSettle();
    await t.tap(find.text('Email'));
    await t.pumpAndSettle();

    await t.tap(find.text('Send code'));
    await t.pump();
    expect(find.text('Enter your current password.'), findsOneWidget);
    expect(codeCalls, isEmpty);

    await t.enterText(find.byType(TextField).at(0), 'secret');
    await t.enterText(find.byType(TextField).at(1), 'new@example.com');
    await t.tap(find.text('Send code'));
    await t.pumpAndSettle();
    expect(codeCalls.single, {
      'path': '/me/verification',
      'change': 'email',
      'current_password': 'secret',
      'value': 'new@example.com',
    });
    expect(find.textContaining('n***@example.com'), findsOneWidget);

    await t.enterText(find.byType(TextField).last, '000000');
    await t.pump();
    await t.tap(find.text('Confirm'));
    await t.pumpAndSettle();
    expect(find.text('Wrong code.'), findsOneWidget);

    await t.enterText(find.byType(TextField).last, '123456');
    await t.pump();
    await t.tap(find.text('Confirm'));
    await t.pumpAndSettle();
    expect(find.text('Email changed.'), findsOneWidget);
    expect(find.text('My details'), findsOneWidget);
    expect(find.text('new@example.com'), findsOneWidget);
    await finish(t);
  });

  testWidgets('a new password is only sent with the code', (t) async {
    codes = true;
    await start(t);
    await openProfile(t);
    await t.tap(find.text('Change password'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).at(0), 'secret');
    await t.enterText(find.byType(TextField).at(1), 'new-secret');
    await t.enterText(find.byType(TextField).at(2), 'new-secret');
    await t.tap(find.text('Send code'));
    await t.pumpAndSettle();
    expect(codeCalls.single, isNot(contains('new_password')));
    expect(codeCalls.single.values, isNot(contains('new-secret')));

    await t.enterText(find.byType(TextField).last, '123456');
    await t.pump();
    await t.tap(find.text('Confirm'));
    await t.pumpAndSettle();
    expect(codeCalls.last['new_password'], 'new-secret');
    expect(find.text('Password changed.'), findsOneWidget);
    await finish(t);
  });

  testWidgets('no package: nothing is shown', (t) async {
    package = null;
    await start(t);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Pay now'), findsNothing);
    expect(find.byType(PackageScreen), findsNothing);
    await finish(t);
  });

  testWidgets('402 during a sale keeps the cart and the Idempotency-Key',
      (t) async {
    await start(t);
    appState.addToCart(appState.products.first);
    await t.pumpAndSettle();
    await t.tap(find.text('Complete sale'));
    await t.pumpAndSettle();
    final charge = find.descendant(
        of: find.byType(PaymentSheet), matching: find.byType(FilledButton));

    package = pkg('ended', endsInDays: -31);
    paid = false;
    await t.tap(charge.last);
    await t.pumpAndSettle();
    expect(find.byType(PackageScreen), findsOneWidget);
    expect(find.text(unpaidMessage), findsOneWidget); // no toast as well
    expect(appState.cart, hasLength(1));

    package = pkg('active');
    paid = true;
    await t.tap(find.text('Try again'));
    await t.pumpAndSettle();
    expect(find.byType(PaymentSheet), findsOneWidget);
    expect(appState.cart, hasLength(1));

    await t.tap(charge.last);
    await t.pumpAndSettle();
    expect(saleKeys, hasLength(2));
    expect(saleKeys.first, isNotEmpty);
    expect(saleKeys[1], saleKeys[0]);
    await finish(t);
  });

  testWidgets('402 while waiting for a payment stops polling, never "failed"',
      (t) async {
    await start(t);
    navigatorKey.currentState!.push(MaterialPageRoute<void>(
        builder: (_) => PaymentWaitScreen(
            payment: Payment.fromJson(
                {'id': 'pay_1', 'status': 'pending', 'amount': 3200}))));
    await t.pump();
    await t.pump(const Duration(seconds: 1));

    package = pkg('ended', endsInDays: -31);
    paid = false;
    await t.pump(const Duration(seconds: 4));
    await t.pump(const Duration(seconds: 1));
    expect(find.byType(PackageScreen), findsOneWidget);
    final polls = paymentPolls;
    await t.pump(const Duration(seconds: 20));
    expect(paymentPolls, polls);
    expect(find.text('Payment failed', skipOffstage: false), findsNothing);

    package = pkg('active');
    paid = true;
    await t.tap(find.text('Try again'));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 5));
    expect(find.byType(PaymentWaitScreen), findsOneWidget);
    expect(paymentPolls, greaterThan(polls));
    await finish(t);
  });

  testWidgets('theme and language are remembered, also after signing out',
      (t) async {
    addTearDown(() {
      appState.themeMode = ThemeMode.light;
      appState.language = 'en';
    });
    await start(t);
    appState.setThemeMode(ThemeMode.dark);
    appState.setLanguage('sw');
    await t.pumpAndSettle();
    await finish(t);

    // What a fresh start of the app begins with.
    appState.themeMode = ThemeMode.light;
    appState.language = 'en';
    await appState.restoreSession();
    expect(appState.themeMode, ThemeMode.dark);
    expect(appState.language, 'sw');
  });

  testWidgets('shops: a page of its own, only the owner can add one',
      (t) async {
    await start(t);
    await openProfile(t);
    expect(find.text('Add Shop Branch'), findsNothing); // it is one tap in
    await t.ensureVisible(find.text('Shops'));
    await t.pumpAndSettle();
    await t.tap(find.text('Shops'));
    await t.pumpAndSettle();
    expect(find.text('Main Shop'), findsOneWidget);
    expect(find.text('Active Shop'), findsOneWidget);
    expect(find.text('Add Shop Branch'), findsOneWidget);
    await finish(t);

    // One shop and not the owner: nothing to choose or add.
    role = 'manager';
    await start(t);
    await openProfile(t);
    expect(find.text('Shops'), findsNothing);
    await finish(t);
  });

  testWidgets('settings: signing out asks first', (t) async {
    await start(t);
    await openProfile(t);
    await t.pumpAndSettle();
    await t.tap(find.text('Sign out'));
    await t.pumpAndSettle();
    expect(find.text('Sign out?'), findsOneWidget);
    await t.tap(find.text('Cancel'));
    await t.pumpAndSettle();
    expect(appState.signedIn, isTrue);

    await t.tap(find.text('Sign out'));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(TextButton, 'Sign out'));
    await t.pumpAndSettle();
    expect(appState.signedIn, isFalse);
    await finish(t);
  });

  for (final lang in ['en', 'sw']) {
    testWidgets('settings on a small phone: account and package ($lang)',
        (t) async {
      t.view.physicalSize = const Size(360, 720);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      addTearDown(() => appState.setLanguage('en'));
      appState.setLanguage(lang);
      package = pkg('active', endsInDays: 3); // the bar shows as well
      permissions = [...permissions, 'shops.edit'];
      await start(t);
      await openProfile(t);
      await t.pumpAndSettle();
      expect(find.textContaining('neema@example.com'), findsOneWidget);
      expect(find.byType(PackageCard), findsNothing);
      await t.tap(find.text(lang == 'sw' ? 'Kifurushi' : 'Subscription'));
      await t.pumpAndSettle();
      expect(find.byType(PackageCard), findsOneWidget);
      await t.tapAt(const Offset(10, 10)); // outside: closes the drawer
      await t.pumpAndSettle();
      expect(find.byType(PackageCard), findsNothing);
      expect(find.text(lang == 'sw' ? 'Lipa sasa' : 'Pay now'), findsOneWidget);
      await t.drag(find.byType(ListView), const Offset(0, -900));
      await t.pumpAndSettle();
      await finish(t);

      package = pkg('ended', endsInDays: -40);
      paid = false;
      await start(t);
      expect(find.byType(PackageScreen), findsOneWidget);
      await finish(t);
    });
  }
}
