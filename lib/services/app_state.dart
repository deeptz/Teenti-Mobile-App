import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/format.dart';
import '../core/settings_store.dart';
import '../models/models.dart';
import 'api_service.dart';

/// App-wide singletons. Screens use these directly.
final ApiClient apiClient = ApiClient();
final ApiService api = ApiService(apiClient);
final AppState appState = AppState(api, apiClient);

/// Lets the app jump back to the first screen when the person is signed out.
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

class AppState extends ChangeNotifier {
  AppState(this.api, this.client) {
    client.onUnauthenticated = _tokenRejected;
    client.onPackageUnpaid = _packageUnpaid;
  }

  final ApiService api;
  final ApiClient client;
  final SettingsStore _settings = SettingsStore();

  /// True while the saved token is being checked at app start.
  bool starting = true;

  /// Set when the app could not reach Teenti at start (show Retry).
  String? startError;

  /// A message for the sign-in screen (e.g. the session ended).
  String? notice;
  String? noticeCode;

  Me? me;
  Shop? currentShop;

  /// True while the business's package isn't paid: the package screen covers
  /// the app. The person stays signed in and the cart is kept.
  bool packageBlocked = false;

  /// The server's message from the last 402 (null before the first one).
  String? packageMessage;

  /// Set at sign-in: the owner's package pop-up shows once per sign-in.
  bool packagePopupDue = false;

  ThemeMode themeMode = ThemeMode.light;
  String language = 'en'; // 'en' or 'sw'

  void setThemeMode(ThemeMode mode) {
    themeMode = mode;
    notifyListeners();
    unawaited(_settings.writeTheme(mode == ThemeMode.dark ? 'dark' : 'light'));
  }

  void setLanguage(String lang) {
    language = lang;
    notifyListeners();
    unawaited(_settings.writeLanguage(lang));
  }

  /// The theme and language chosen last time on this phone.
  Future<void> _loadSettings() async {
    final (theme, lang) =
        await (_settings.readTheme(), _settings.readLanguage()).wait;
    if (theme != null) {
      themeMode = theme == 'dark' ? ThemeMode.dark : ThemeMode.light;
    }
    if (lang == 'en' || lang == 'sw') language = lang!;
    notifyListeners();
  }

  List<Product> products = [];
  bool productsLoading = false;
  String? productsError;

  final List<CartLine> cart = [];

  bool get signedIn => me != null;

  /// Menus and buttons are built from permissions, not from the role name.
  bool can(String permission) => me?.can(permission) ?? false;

  List<Shop> get shops => me?.shops ?? const [];

  /// Owners (and staff with no shop) can pick a shop. Shop staff never see a picker.
  bool get canPickShop =>
      me != null && me!.user.shopId == null && me!.shops.length > 1;

  // ------------------------------------------------------------ start-up

  /// Reads the saved token and calls GET /me (settings can change on the
  /// website, so this runs every time the app opens).
  Future<void> restoreSession() async {
    starting = true;
    startError = null;
    notifyListeners();

    await _loadSettings();
    final saved = await client.tokens.read();
    if (saved == null) {
      starting = false;
      notifyListeners();
      return;
    }
    client.token = saved;
    try {
      _applyMe(await api.me());
    } on ApiException catch (e) {
      if (e.isOffline) {
        // Keep the token: the person is probably just out of signal.
        startError = e.message;
      } else if (client.token != null) {
        // Blocked (terms not accepted, account turned off...). Go to sign-in
        // and show the server's message.
        await _clearSession();
        notice = e.message;
        noticeCode = e.code;
      }
      // For 401 the client already cleared everything via _tokenRejected.
    }
    starting = false;
    notifyListeners();
  }

  /// Refreshes GET /me quietly (for example when the app comes back to the
  /// front), so changes made on the website are picked up.
  Future<void> refreshMe() async {
    try {
      await _reloadMe();
    } catch (_) {}
  }

  /// "Try again" on the package screen. Returns true when access is back.
  /// Throws an [ApiException] if Teenti couldn't be reached.
  Future<bool> recheckPackage() async {
    await _reloadMe();
    return !packageBlocked;
  }

  Future<void> _reloadMe() async {
    final token = client.token;
    if (me == null || token == null) return;
    final fresh = await api.me();
    if (client.token != token) return; // signed out in the meantime
    final wasBlocked = packageBlocked;
    _applyMe(fresh);
    notifyListeners();
    if (wasBlocked && !packageBlocked) unawaited(loadProducts());
  }

  /// Takes over a new GET /me (or sign-in) answer.
  void _applyMe(Me fresh) {
    me = fresh;
    packageBlocked = fresh.package?.isBlocked ?? false;
    if (!packageBlocked) packageMessage = null;
    _pickShop();
  }

  /// Any call answered 402. Access can stop while the app is open.
  void _packageUnpaid(String message) {
    if (me == null) return;
    packageMessage = message;
    if (packageBlocked) return;
    packageBlocked = true;
    notifyListeners();
    unawaited(_updatePackageStatus());
  }

  /// After a 402, gets the new status (`ended` keeps Collections open,
  /// `unpaid` doesn't). It never opens the app again by itself: the server
  /// has just said no, so that waits for "Try again".
  Future<void> _updatePackageStatus() async {
    final token = client.token;
    try {
      final fresh = await api.me();
      if (client.token != token || !packageBlocked) return;
      me = fresh;
      notifyListeners();
    } catch (_) {}
  }

  // ---------------------------------------------------------- sign in/out

  Future<void> signIn(String email, String password) async {
    final result =
    await api.login(email, password, 'Teenti app on ${Platform.operatingSystem}');
    client.token = result.token;
    await client.tokens.write(result.token);
    notice = null;
    noticeCode = null;
    packagePopupDue = true;
    _applyMe(result.me);
    // Close sign-up / "Check your email" if they are open.
    navigatorKey.currentState?.popUntil((r) => r.isFirst);
    notifyListeners();
  }

  Future<void> signOut() async {
    try {
      await api.logout();
    } catch (_) {
      // Even if the server can't be reached, forget the token on this phone.
    }
    await _clearSession();
    notifyListeners();
  }

  /// The server said the token is no longer valid (expired, signed out
  /// elsewhere, account off, password reset).
  void _tokenRejected() {
    if (client.token == null) return;
    _resetLocal();
    unawaited(client.tokens.clear());
    notice = 'Your session has ended. Please sign in again.';
    noticeCode = 'unauthenticated';
    notifyListeners();
  }

  Future<void> _clearSession() async {
    _resetLocal();
    await client.tokens.clear();
  }

  /// Forgets the person and everything loaded for them (synchronously).
  void _resetLocal() {
    client.token = null;
    me = null;
    currentShop = null;
    packageBlocked = false;
    packageMessage = null;
    packagePopupDue = false;
    products = [];
    productsError = null;
    cart.clear();
    // Close any open screens so the sign-in screen is visible.
    navigatorKey.currentState?.popUntil((r) => r.isFirst);
  }

  // ---------------------------------------------------------------- shops

  void _pickShop() {
    final m = me;
    if (m == null || m.shops.isEmpty) {
      currentShop = null;
      return;
    }
    final fixed = m.user.shopId;
    if (fixed != null) {
      currentShop = m.shops.firstWhere((s) => s.id == fixed,
          orElse: () => m.shops.first);
      return;
    }
    final keep = currentShop;
    currentShop = keep != null && m.shops.any((s) => s.id == keep.id)
        ? m.shops.firstWhere((s) => s.id == keep.id)
        : m.shops.first;
  }

  Future<void> selectShop(Shop shop) async {
    if (currentShop?.id == shop.id) return;
    currentShop = shop;
    cart.clear(); // stock is different in another shop
    products = [];
    notifyListeners();
    await loadProducts();
  }

  // ------------------------------------------------------------- products

  /// Loads the catalogue for the current shop (no paging). Call it when the
  /// till opens and after each sale.
  Future<void> loadProducts() async {
    final shop = currentShop;
    if (shop == null || packageBlocked) return;
    if (!(can('sell') || can('products.edit') || can('stock.edit'))) return;

    productsLoading = true;
    productsError = null;
    notifyListeners();
    try {
      products = await api.products(shopId: shop.id);
    } on ApiException catch (e) {
      productsError = e.message;
    }
    productsLoading = false;
    notifyListeners();
  }

  // ----------------------------------------------------------------- cart

  /// Returns an error message, or null when added.
  String? addToCart(Product p, {double qty = 1}) {
    final i = cart.indexWhere((l) => l.product.id == p.id);
    final have = i == -1 ? 0.0 : cart[i].qty;
    if (have + qty > p.stock + 0.000001) {
      return 'Only ${qtyText(p.stock)} ${p.unit} of ${p.name} left in ${currentShop?.name ?? 'this shop'}.';
    }
    if (i == -1) {
      cart.add(CartLine(p, qty));
    } else {
      cart[i].qty = have + qty;
    }
    notifyListeners();
    return null;
  }

  /// Returns an error message, or null. A quantity of 0 or less removes the line.
  String? setQty(CartLine line, double qty) {
    if (qty <= 0) {
      cart.remove(line);
      notifyListeners();
      return null;
    }
    if (qty > line.product.stock + 0.000001) {
      return 'Only ${qtyText(line.product.stock)} ${line.product.unit} of ${line.product.name} left in ${currentShop?.name ?? 'this shop'}.';
    }
    line.qty = qty;
    notifyListeners();
    return null;
  }

  void setPrice(CartLine line, double? price) {
    line.unitPrice = price;
    notifyListeners();
  }

  /// Puts back a line that was just removed, with its quantity and price.
  void restoreLine(CartLine line, int index) {
    if (cart.any((l) => l.product.id == line.product.id)) return;
    cart.insert(index.clamp(0, cart.length), line);
    notifyListeners();
  }

  /// What the customer pays for the cart. The till shows it right away; the
  /// amount that counts is the server's quote on the payment sheet.
  double get cartTotal {
    final added = me?.business.pricesIncludeVat == false;
    return cart.fold(added ? cartVat : 0.0, (sum, l) => sum + l.total);
  }

  /// The VAT inside [cartTotal]: 0 when the business is not VAT-registered.
  double get cartVat {
    final b = me?.business;
    if (b == null || !b.vatRegistered) return 0;
    final part = b.vatRate / (b.pricesIncludeVat ? 100 + b.vatRate : 100);
    return cart.fold(
        0, (sum, l) => l.product.vatExempt ? sum : sum + l.total * part);
  }

  void removeLine(CartLine line) {
    cart.remove(line);
    notifyListeners();
  }

  void clearCart() {
    cart.clear();
    notifyListeners();
  }

  /// The body that POST /sales/quote, /sales and /payments (inside `sale`) take.
  Map<String, dynamic> cartBody({
    String? method,
    double? amountPaid,
    Map<String, dynamic>? customer,
    String? note,
  }) {
    final canEditPrice = can('products.edit');
    final payload = <String, dynamic>{
      'shop_id': currentShop?.id,
      'items': cart.map((l) {
        final j = l.toJson();
        // Only people with products.edit may change the price.
        if (!canEditPrice) j.remove('unit_price');
        return j;
      }).toList(),
    };
    if (method != null) payload['payment_method'] = method;
    if (amountPaid != null) payload['amount_paid'] = amountPaid;
    if (customer != null && customer.isNotEmpty) payload['customer'] = customer;
    if (note != null && note.trim().isNotEmpty) payload['note'] = note.trim();
    return payload;
  }
}
