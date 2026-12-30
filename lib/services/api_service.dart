import '../core/api_client.dart';
import '../models/models.dart';

class LoginResult {
  const LoginResult(this.token, this.me);
  final String token;
  final Me me;
}

class SignUpResult {
  const SignUpResult(this.confirmationRequired, this.message);

  /// False: the owner can sign in straight away.
  final bool confirmationRequired;
  final String message;
}

class SalesPage {
  const SalesPage(this.items, this.nextBefore);
  final List<SaleSummary> items;

  /// Pass this as `before` to get the next page. Null on the last page.
  final String? nextBefore;
}

Map<String, dynamic> _obj(Map<String, dynamic> r) {
  final d = r['data'];
  return d is Map ? d.cast<String, dynamic>() : <String, dynamic>{};
}

List<Map<String, dynamic>> _list(Map<String, dynamic> r) {
  final d = r['data'];
  return d is List
      ? d.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList()
      : <Map<String, dynamic>>[];
}

/// One method per endpoint of the Teenti Mobile App API (v1).
/// Base URL: https://teenti.com/api/mobile/v1  (see api_client.dart).
class ApiService {
  ApiService(this.client);

  final ApiClient client;

  // ------------------------------------------------------------ account

  /// GET /packages (no token needed).
  Future<List<PackageOffer>> packages() async =>
      _list(await client.get('/packages')).map(PackageOffer.fromJson).toList();

  /// POST /auth/sign-up. Creates a business and its owner; there is no token
  /// in the reply. Only call it when the owner has ticked the Terms box.
  Future<SignUpResult> signUp({
    required String businessName,
    required String name,
    required String email,
    required String password,
    required String package,
    String shopName = '',
    String shopLocation = '',
  }) async {
    final d = _obj(await client.post('/auth/sign-up', auth: false, body: {
      'business_name': businessName,
      'name': name,
      'email': email,
      'password': password,
      'package': package,
      if (shopName.isNotEmpty) 'shop_name': shopName,
      if (shopLocation.isNotEmpty) 'shop_location': shopLocation,
      'accept_terms': true,
    }));
    return SignUpResult(
      d['email_confirmation_required'] != false,
      d['message']?.toString() ??
          'We sent a link to $email. Open it to confirm your email, then sign in.',
    );
  }

  /// POST /auth/resend-confirmation. Returns the message to show as it is.
  Future<String> resendConfirmation(String email) async {
    final r = await client.post('/auth/resend-confirmation',
        auth: false, body: {'email': email});
    return _obj(r)['message']?.toString() ??
        "If that email has an account waiting to be confirmed, we've sent a new link.";
  }

  /// POST /auth/login
  Future<LoginResult> login(
      String email, String password, String deviceName) async {
    final r = await client.post('/auth/login', auth: false, body: {
      'email': email,
      'password': password,
      if (deviceName.isNotEmpty) 'device_name': deviceName,
    });
    final d = _obj(r);
    return LoginResult(d['token']?.toString() ?? '', Me.fromJson(d));
  }

  /// POST /auth/logout
  Future<void> logout() => client.post('/auth/logout');

  /// POST /auth/forgot-password. Returns the message to show as it is.
  Future<String> forgotPassword(String email) async {
    final r = await client
        .post('/auth/forgot-password', auth: false, body: {'email': email});
    return _obj(r)['message']?.toString() ??
        'If that email has a Teenti account, we have sent a link to reset the password.';
  }

  /// GET /me (call it every time the app opens).
  Future<Me> me() async => Me.fromJson(_obj(await client.get('/me')));

  /// POST /me/password
  Future<void> changePassword(String current, String next) =>
      client.post('/me/password',
          body: {'current_password': current, 'new_password': next});

  /// POST /me/verification : checks the password and sends a code. Nothing is
  /// changed yet. See docs/verification-api.md.
  Future<CodeRequest> requestCode({
    required String change,
    required String currentPassword,
    String? value,
  }) async =>
      CodeRequest.fromJson(_obj(await client.post('/me/verification', body: {
        'change': change,
        'current_password': currentPassword,
        if (value != null) 'value': value,
      })));

  /// POST /me/verification/{id}/confirm : makes the change.
  Future<void> confirmCode(String id, String code, {String? newPassword}) =>
      client.post('/me/verification/$id/confirm', body: {
        'code': code,
        if (newPassword != null) 'new_password': newPassword,
      });

  // ------------------------------------- shops, categories and products

  /// GET /shops
  Future<List<Shop>> shops() async =>
      _list(await client.get('/shops')).map(Shop.fromJson).toList();

  /// GET /categories
  Future<List<Category>> categories() async =>
      _list(await client.get('/categories')).map(Category.fromJson).toList();

  /// POST /categories (products.edit). Returns the existing one if the name exists.
  Future<Category> addCategory(String name) async => Category.fromJson(
      _obj(await client.post('/categories', body: {'name': name})));

  /// GET /products : the whole catalogue in one reply (no paging).
  Future<List<Product>> products({
    int? shopId,
    String? q,
    String? sku,
    int? categoryId,
    String? status,
    bool includeArchived = false,
  }) async {
    final r = await client.get('/products', query: {
      'shop_id': shopId,
      'q': q,
      'sku': sku,
      'category_id': categoryId,
      'status': status,
      if (includeArchived) 'include_archived': 'true',
    });
    return _list(r).map(Product.fromJson).toList();
  }

  /// GET /products/{id}
  Future<Product> product(int id) async =>
      Product.fromJson(_obj(await client.get('/products/$id')));

  /// POST /products (products.edit)
  Future<Product> createProduct(Map<String, dynamic> body) async =>
      Product.fromJson(_obj(await client.post('/products', body: body)));

  /// PATCH /products/{id} (products.edit): send only the fields that change.
  Future<Product> updateProduct(int id, Map<String, dynamic> body) async =>
      Product.fromJson(_obj(await client.patch('/products/$id', body: body)));

  // -------------------------------------------------------------- stock

  /// POST /stock/changes (stock.edit): restock, count or transfer.
  Future<Product> stockChange(Map<String, dynamic> body) async =>
      Product.fromJson(_obj(await client.post('/stock/changes', body: body)));

  /// GET /stock/low
  Future<List<Product>> lowStock({int? shopId}) async {
    final r = await client.get('/stock/low', query: {'shop_id': shopId});
    return _list(r).map(Product.fromJson).toList();
  }

  // ------------------------------------------------------------ selling

  /// POST /sales/quote : checks the cart and returns the server's totals.
  Future<Quote> quote(Map<String, dynamic> cart) async =>
      Quote.fromJson(_obj(await client.post('/sales/quote', body: cart)));

  /// POST /sales (needs an Idempotency-Key: one per confirmed sale).
  Future<Sale> createSale(Map<String, dynamic> cart, String key) async =>
      Sale.fromJson(
          _obj(await client.post('/sales', body: cart, idempotencyKey: key)));

  /// GET /sales
  Future<SalesPage> sales({
    String? from,
    String? to,
    int? shopId,
    String? q,
    String? status,
    int limit = 50,
    String? before,
  }) async {
    final r = await client.get('/sales', query: {
      'from': from,
      'to': to,
      'shop_id': shopId,
      'q': q,
      'status': status,
      'limit': limit,
      'before': before,
    });
    return SalesPage(
      _list(r).map(SaleSummary.fromJson).toList(),
      r['next_before']?.toString(),
    );
  }

  /// GET /sales/{id}
  Future<Sale> sale(int id) async =>
      Sale.fromJson(_obj(await client.get('/sales/$id')));

  /// POST /sales/{id}/void (sales.void)
  Future<Sale> voidSale(int id, String reason) async => Sale.fromJson(
      _obj(await client.post('/sales/$id/void', body: {'reason': reason})));

  /// POST /sales/{id}/shared : tell Teenti a receipt was printed / sent.
  /// [channel] is "print" or "whatsapp".
  Future<void> markShared(int id, String channel) =>
      client.post('/sales/$id/shared', body: {'channel': channel});

  // --------------------------------------------------------- mobile money

  /// POST /payments : sends a prompt to the customer's phone.
  /// [body] is `{ sale: {cart}, phone, network }`.
  Future<Payment> createPayment(Map<String, dynamic> body, String key) async =>
      Payment.fromJson(
          _obj(await client.post('/payments', body: body, idempotencyKey: key)));

  /// GET /payments/{id} : poll this every 3-5 seconds while pending.
  Future<Payment> payment(String id) async =>
      Payment.fromJson(_obj(await client.get('/payments/$id')));

  /// POST /payments/{id}/cancel : stop waiting. Returns null if the server
  /// did not send the payment back.
  Future<Payment?> cancelPayment(String id) async {
    final d = _obj(await client.post('/payments/$id/cancel'));
    return d.containsKey('status') ? Payment.fromJson(d) : null;
  }

  /// GET /payments : recent till payments (use status "pending" at app start).
  Future<List<Payment>> payments({String? status, int? shopId, int? limit}) async {
    final r = await client.get('/payments',
        query: {'status': status, 'shop_id': shopId, 'limit': limit});
    return _list(r).map(Payment.fromJson).toList();
  }

  // ------------------------------------------------------------- reports

  /// GET /reports/summary (reports.view). Default period: today.
  Future<Map<String, dynamic>> summary(
      {String? from, String? to, int? shopId}) async =>
      _obj(await client.get('/reports/summary',
          query: {'from': from, 'to': to, 'shop_id': shopId}));

  /// GET /reports/my-day (sell): the signed-in person's own sales for a day.
  Future<Map<String, dynamic>> myDay({String? date}) async =>
      _obj(await client.get('/reports/my-day', query: {'date': date}));

  // --------------------------------------------------------- collections

  /// GET /collections/balance (collections.view)
  Future<Map<String, dynamic>> collectionsBalance() async =>
      _obj(await client.get('/collections/balance'));

  /// GET /collections (collections.view). Returns the whole reply:
  /// `data`, `totals`, `limit`, `offset`.
  Future<Map<String, dynamic>> collections({
    String? status,
    String? source,
    String? from,
    String? to,
    String? q,
    int limit = 50,
    int offset = 0,
  }) =>
      client.get('/collections', query: {
        'status': status,
        'source': source,
        'from': from,
        'to': to,
        'q': q,
        'limit': limit,
        'offset': offset,
      });

  // ----------------------------------------------------------- customers

  /// GET /customers (customers.view). Returns the whole reply:
  /// `data`, `total`, `limit`, `offset`.
  Future<Map<String, dynamic>> customers(
      {String? q, int limit = 50, int offset = 0}) =>
      client.get('/customers',
          query: {'q': q, 'limit': limit, 'offset': offset});
}
