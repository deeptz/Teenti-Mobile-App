import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:teenti_app/core/format.dart';
import 'package:teenti_app/core/i18n.dart';
import 'package:teenti_app/main.dart';
import 'package:teenti_app/models/models.dart';
import 'package:teenti_app/screens/payment_sheet.dart';
import 'package:teenti_app/screens/package_screen.dart';
import 'package:teenti_app/screens/payment_wait_screen.dart';
import 'package:teenti_app/services/app_state.dart';
import 'package:teenti_app/widgets/package_widgets.dart';
import 'package:teenti_app/widgets/shop_picker.dart';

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
        'shop_id': staffShop,
      },
      'permissions': permissions,
      'business': {'name': 'Test Shop'},
      'package': package,
      'shops': shops,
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

Map<String, dynamic>? summary;
List<Map<String, String>> productQueries = [];
List<Map<String, dynamic>> shops = [];
int? staffShop;
List<String?> askedShops = [];
List<Map<String, dynamic>>? salesRows;
bool moreFails = false;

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
  if (path == '/products') {
    productQueries.add(r.url.queryParameters);
    return ok([productJson]);
  }
  if (path == '/reports/summary' || (path == '/sales' && r.method == 'GET')) {
    askedShops.add(r.url.queryParameters['shop_id']);
  }
  if (path == '/sales' && r.method == 'GET' && salesRows != null) {
    final before = r.url.queryParameters['before'];
    if (before == null || !moreFails) {
      final rows = salesRows!;
      final page = before == null ? rows.take(50) : rows.skip(50);
      return http.Response(
          jsonEncode({
            'data': page.toList(),
            'next_before':
                before == null && rows.length > 50 ? 'page2' : null,
          }),
          200);
    }
  }
  if (path == '/reports/summary' && summary != null) return ok(summary);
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
    summary = null;
    productQueries = [];
    staffShop = null;
    askedShops = [];
    salesRows = null;
    moreFails = false;
    shops = [
      {'id': 1, 'name': 'Main Shop'}
    ];
  });

  Future<void> start(WidgetTester t) async {
    appState.starting = false;
    await t.pumpWidget(const TeentiApp());
    await appState.signIn('neema@example.com', 'secret');
    await t.pumpAndSettle();
  }

  Future<void> openProfile(WidgetTester t) async {
    await t.tap(find.byTooltip(tr('Profile')));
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
    await t.tap(find.textContaining('Complete sale'));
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

  testWidgets('business details: for everyone, only the owner can edit',
      (t) async {
    for (final (who, found) in [
      ('owner', findsOneWidget),
      ('manager', findsNothing),
    ]) {
      role = who;
      await start(t);
      await openProfile(t);
      // The test business has no TIN.
      expect(find.text('Add your TIN', skipOffstage: false), found,
          reason: who);
      await t.ensureVisible(find.text('Test Shop'));
      await t.pumpAndSettle();
      await t.tap(find.text('Test Shop'));
      await t.pumpAndSettle();
      expect(find.text('Business details'), findsOneWidget);
      expect(find.text('Address'), findsOneWidget);
      expect(find.text('Not added'), findsWidgets);
      await t.drag(find.byType(ListView).last, const Offset(0, -900));
      await t.pumpAndSettle();
      expect(find.text('Not VAT-registered'), findsOneWidget);
      expect(find.text('Edit business details'), found, reason: who);
      await finish(t);
    }
  });

  testWidgets('dashboard: one main number, five best sellers, no lone shop',
      (t) async {
    permissions = ['sell', 'reports.view', 'costs.view'];
    summary = {
      'totals': {
        'sales': 12,
        'revenue': 90000,
        'cost': 60000,
        'profit': 30000,
      },
      'daily': [
        {'date': '2026-12-01', 'revenue': 30000},
        {'date': '2026-12-03', 'revenue': 60000},
      ],
      'top_products': [
        for (var i = 1; i <= 7; i++)
          {'name': 'Item $i', 'qty': 1, 'unit': 'pcs', 'revenue': 1000, 'profit': 77}
      ],
      'by_payment_method': [
        {'payment_method': 'cash', 'sales': 12, 'revenue': 90000}
      ],
      'by_shop': [
        {'name': 'main shop', 'sales': 12, 'revenue': 90000}
      ],
      'stock_alerts': {'low_stock': 2, 'out_of_stock': 0},
    };
    t.view.physicalSize = const Size(1080, 6000);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await start(t);
    await t.tap(find.descendant(
        of: find.byType(NavigationBar),
        matching: find.byIcon(Icons.insights_rounded)));
    await t.pumpAndSettle();
    expect(find.text('Revenue today'), findsOneWidget);
    expect(find.text('12 sales'), findsWidgets);
    expect(find.text('Profit'), findsOneWidget);
    expect(find.text('VAT'), findsNothing); // not VAT-registered
    expect(find.text('2 low on stock'), findsOneWidget);
    expect(find.text('Best: 03/12/2026'), findsOneWidget);
    expect(find.text('Shops'), findsNothing);
    expect(find.text('Item 5'), findsOneWidget);
    expect(find.textContaining('TZS 77'), findsNothing); // only in total
    expect(find.text('Item 6'), findsNothing);
    await t.tap(find.text('Show all 7'));
    await t.pumpAndSettle();
    expect(find.text('Item 7'), findsOneWidget);
    await t.tap(find.text('2 low on stock'));
    await t.pumpAndSettle();
    expect(find.text('Stock alerts'), findsOneWidget);
    expect(find.text('Sukari 1kg'), findsOneWidget);
    expect(productQueries.last['status'], 'low_stock');
    await finish(t);
  });

  testWidgets('dashboard: no cost or profit without costs.view', (t) async {
    permissions = ['sell', 'reports.view'];
    summary = {
      'totals': {'sales': 1, 'revenue': 900, 'cost': 600, 'profit': 300},
      'top_products': [
        {'name': 'Item 1', 'qty': 1, 'revenue': 900, 'profit': 300}
      ],
    };
    await start(t);
    await t.tap(find.descendant(
        of: find.byType(NavigationBar),
        matching: find.byIcon(Icons.insights_rounded)));
    await t.pumpAndSettle();
    expect(find.text('Revenue today'), findsOneWidget);
    expect(find.text('Item 1', skipOffstage: false), findsOneWidget);
    expect(find.text('Cost of goods', skipOffstage: false), findsNothing);
    expect(find.textContaining(RegExp('profit', caseSensitive: false),
        skipOffstage: false), findsNothing);
    await finish(t);
  });

  testWidgets('sales: by day in Tanzania, voided sales not in the total',
      (t) async {
    permissions = ['sell', 'sales.view', 'costs.view'];
    final now = tzNow();
    // Half past midnight in Tanzania is still the day before in UTC.
    final early = DateTime.utc(now.year, now.month, now.day, 0, 30)
        .subtract(const Duration(hours: 3));
    Map<String, dynamic> sale(int id, DateTime at, num total, String status) =>
        {
          'id': id,
          'receipt_no': 'R-$id',
          'created_at': at.toIso8601String(),
          'payment_method': 'cash',
          'total': total,
          'profit': 77,
          'status': status,
        };
    salesRows = [
      sale(3, early, 5000, 'completed'),
      sale(2, early, 900, 'voided'),
      sale(1, early.subtract(const Duration(days: 1)), 2000, 'completed'),
    ];
    await start(t);
    await t.tap(find.descendant(
        of: find.byType(NavigationBar),
        matching: find.byIcon(Icons.receipt_long_rounded)));
    await t.pumpAndSettle();
    expect(find.text('Today'), findsNWidgets(2)); // the filter and the day
    expect(find.text('Yesterday'), findsOneWidget);
    expect(find.text('TZS 5,000'), findsNWidgets(2)); // the sale and the day
    expect(find.text('00:30 · Cash'), findsNWidgets(3));
    expect(find.text('Voided'), findsOneWidget);
    expect(find.textContaining('Profit'), findsNothing);
    await finish(t);
  });

  testWidgets('sales: the next ones load while scrolling', (t) async {
    permissions = ['sell', 'sales.view'];
    salesRows = [
      for (var i = 1; i <= 60; i++)
        {
          'id': i,
          'receipt_no': 'R-$i',
          'created_at': '2026-01-05T09:00:00Z',
          'payment_method': 'cash',
          'total': 100,
        }
    ];
    moreFails = true;
    await start(t);
    await t.tap(find.descendant(
        of: find.byType(NavigationBar),
        matching: find.byIcon(Icons.receipt_long_rounded)));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.text('R-1'), findsOneWidget);
    expect(find.text('R-50'), findsNothing); // not built yet

    final list = find.descendant(
        of: find.byType(CustomScrollView), matching: find.byType(Scrollable));
    await t.scrollUntilVisible(find.text('Try again'), 400, scrollable: list);
    await t.pumpAndSettle();
    expect(find.text('R-50'), findsOneWidget); // the list is still there
    moreFails = false;
    await t.tap(find.text('Try again'));
    await t.pumpAndSettle();
    await t.scrollUntilVisible(find.text('R-60'), 400, scrollable: list);
    expect(find.text('Try again'), findsNothing);
    await finish(t);
  });

  testWidgets('shop staff only ask for their own shop', (t) async {
    role = 'staff';
    staffShop = 2;
    permissions = ['sell', 'sales.view', 'reports.view'];
    shops = [
      {'id': 1, 'name': 'Main Shop'},
      {'id': 2, 'name': 'Kariakoo'},
    ];
    summary = {
      'totals': {'sales': 0, 'revenue': 0},
    };
    await start(t);
    for (final icon in [Icons.insights_rounded, Icons.receipt_long_rounded]) {
      await t.tap(find.descendant(
          of: find.byType(NavigationBar), matching: find.byIcon(icon)));
      await t.pumpAndSettle();
      expect(find.byType(ShopPicker), findsNothing);
    }
    expect(askedShops.length, greaterThanOrEqualTo(2));
    expect(askedShops.toSet(), {'2'});
    await finish(t);
  });

  testWidgets('dashboard: the shop list opens below the field', (t) async {
    permissions = ['sell', 'reports.view'];
    shops = [
      {'id': 1, 'name': 'Main Shop'},
      {'id': 2, 'name': 'kariakoo'},
    ];
    summary = {
      'totals': {'sales': 0, 'revenue': 0},
    };
    await start(t);
    await t.tap(find.descendant(
        of: find.byType(NavigationBar),
        matching: find.byIcon(Icons.insights_rounded)));
    await t.pumpAndSettle();
    final field = t.getRect(find.byType(ShopPicker));
    await t.tap(find.byType(ShopPicker));
    await t.pumpAndSettle();
    expect(t.getRect(find.byType(MenuItemButton).first).top,
        greaterThanOrEqualTo(field.bottom - 1));
    await t.tap(find.text('Kariakoo'));
    await t.pumpAndSettle();
    expect(find.byType(MenuItemButton), findsNothing);
    expect(find.text('Kariakoo'), findsOneWidget);
    await finish(t);
  });

  testWidgets('till: stays on the products, shows the total, undo restores',
      (t) async {
    await start(t);
    await t.enterText(find.byType(TextField), 'suk');
    await t.pumpAndSettle();
    await t.tap(find.text('Sukari 1kg'));
    await t.pumpAndSettle();
    expect(find.text('suk'), findsNothing); // ready for the next search
    await t.tap(find.text('Sukari 1kg'));
    await t.pumpAndSettle();
    expect(find.text('× 2'), findsOneWidget);
    expect(find.text('Complete sale · TZS 6,400'), findsOneWidget);

    await t.tap(find.text('Cart (1)'));
    await t.pumpAndSettle();
    expect(find.text('TZS 6,400'), findsOneWidget);
    expect(find.text('TZS 3,200 · pcs'), findsOneWidget);
    await t.tap(find.byIcon(Icons.remove_circle_outline_rounded));
    await t.pumpAndSettle();
    appState.setPrice(appState.cart.single, 3000);
    await t.pumpAndSettle();
    await t.tap(find.byIcon(Icons.remove_circle_outline_rounded));
    await t.pumpAndSettle();
    expect(appState.cart, isEmpty);
    await t.tap(find.text('Undo'));
    await t.pumpAndSettle();
    expect(appState.cart.single.unitPrice, 3000);

    // The message leaves by itself, also with a button in it.
    await t.tap(find.byIcon(Icons.remove_circle_outline_rounded));
    await t.pumpAndSettle();
    expect(find.text('Undo'), findsOneWidget);
    await t.pump(const Duration(seconds: 5));
    await t.pumpAndSettle();
    expect(find.text('Undo'), findsNothing);
    appState.clearCart();
    await finish(t);
  });

  testWidgets('theme and language change with one tap', (t) async {
    addTearDown(() {
      appState.themeMode = ThemeMode.light;
      appState.language = 'en';
    });
    await start(t);
    await openProfile(t);
    await t.scrollUntilVisible(find.text('SW'), 200,
        scrollable: find.byType(Scrollable).last);
    await t.pumpAndSettle();
    IconData? thumb() =>
        t.widget<Switch>(find.byType(Switch)).thumbIcon?.resolve({})?.icon;
    await t.tap(find.byType(Switch));
    await t.pumpAndSettle();
    expect(appState.themeMode, ThemeMode.dark);
    expect(thumb(), Icons.dark_mode_rounded);
    await t.tap(find.text('App Theme')); // the row works too
    await t.pumpAndSettle();
    expect(appState.themeMode, ThemeMode.light);
    expect(thumb(), Icons.light_mode_rounded);
    await t.tap(find.text('SW'));
    await t.pumpAndSettle();
    expect(appState.language, 'sw');
    expect(find.text('Mandhari ya Programu'), findsOneWidget);
    appState.setLanguage('en');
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
