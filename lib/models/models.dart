// Data classes that match the Teenti Mobile App API (v1) JSON.
//
// Money is TZS. Numbers may arrive as int or double, so every number is read
// through the helpers below.

double _d(dynamic v) =>
    v is num ? v.toDouble() : (double.tryParse('${v ?? ''}') ?? 0);
double? _dn(dynamic v) => v == null ? null : _d(v);
int _i(dynamic v) => v is num ? v.toInt() : (int.tryParse('${v ?? ''}') ?? 0);
int? _in(dynamic v) => v == null ? null : _i(v);
String? _s(dynamic v) => v?.toString();
DateTime? _dt(dynamic v) => v == null ? null : DateTime.tryParse('$v');
Map<String, dynamic> _m(dynamic v) =>
    v is Map ? v.cast<String, dynamic>() : <String, dynamic>{};
List<Map<String, dynamic>> _l(dynamic v) =>
    v is List ? v.map((e) => _m(e)).toList() : <Map<String, dynamic>>[];

String _title(String v) => v.isEmpty
    ? v
    : v[0].toUpperCase() + v.substring(1).replaceAll('_', ' ');

// ---------------------------------------------------------------- account

class AppUser {
  AppUser.fromJson(Map<String, dynamic> j)
      : id = _i(j['id']),
        name = _s(j['name']) ?? '',
        email = _s(j['email']) ?? '',
        phone = _s(j['phone']),
        role = _s(j['role']) ?? '',
        roleLabel = _s(j['role_label']) ?? '',
        shopId = _in(j['shop_id']),
        shopName = _s(j['shop_name']);

  final int id;
  final String name;
  final String email;

  /// Null when there is none, or when the server doesn't send it yet.
  final String? phone;
  final String role;
  final String roleLabel;

  /// Only for package messages (only the owner can pay). Everything else is
  /// decided by permissions.
  bool get isOwner => role == 'owner';

  /// Set for shop staff: they only see and sell in this one shop.
  final int? shopId;
  final String? shopName;
}

class Business {
  Business.fromJson(Map<String, dynamic> j)
      : name = _s(j['name']) ?? '',
        phone = _s(j['phone']),
        email = _s(j['email']),
        address = _s(j['address']),
        tin = _s(j['tin']),
        vrn = _s(j['vrn']),
        vatRegistered = j['vat_registered'] == true,
        vatRate = _d(j['vat_rate']),
        pricesIncludeVat = j['prices_include_vat'] == true,
        receiptFooter = _s(j['receipt_footer']);

  final String name;
  final String? phone;
  final String? email;
  final String? address;
  final String? tin;
  final String? vrn;
  final bool vatRegistered;

  /// Percent, e.g. 18 (not 0.18).
  final double vatRate;
  final bool pricesIncludeVat;
  final String? receiptFooter;
}

class Shop {
  Shop.fromJson(Map<String, dynamic> j)
      : id = _i(j['id']),
        name = _s(j['name']) ?? '',
        location = _s(j['location']),
        phone = _s(j['phone']);

  final int id;
  final String name;
  final String? location;
  final String? phone;
}

/// A `{ value, label }` pair: payment methods and mobile money networks.
class Option {
  const Option(this.value, this.label);
  Option.fromJson(Map<String, dynamic> j)
      : value = _s(j['value']) ?? '',
        label = _s(j['label']) ?? '';

  final String value;
  final String label;
}

class MobileMoney {
  MobileMoney.fromJson(Map<String, dynamic> j)
      : enabled = j['enabled'] == true,
        feePercent = _d(j['fee_percent']),
        feePaidBy = _s(j['fee_paid_by']) ?? 'business',
        maxAmount = _d(j['max_amount']),
        networks = _l(j['networks']).map(Option.fromJson).toList();

  final bool enabled;
  final double feePercent;
  final String feePaidBy;
  final double maxAmount;
  final List<Option> networks;

  String networkLabel(String value) => networks
      .firstWhere((o) => o.value == value,
      orElse: () => Option(value, _title(value)))
      .label;
}

/// The business's Teenti package (what it pays Teenti for).
class TeentiPackage {
  TeentiPackage.fromJson(Map<String, dynamic> j)
      : id = _s(j['id']),
        name = _s(j['name']),
        status = _s(j['status']) ?? '',
        endsAt = _dt(j['ends_at']),
        accessUntil = _dt(j['access_until']);

  /// Null (with [name]) when the business hasn't chosen a package yet.
  final String? id;
  final String? name;

  /// active, free, grace, ended or unpaid. Anything else is treated like
  /// active: the server still decides what is allowed.
  final String status;

  /// When the paid time (or the free month) ends. Null if never paid.
  final DateTime? endsAt;

  /// When the app stops working if nobody pays. Null if never paid.
  final DateTime? accessUntil;

  bool get isFree => status == 'free';
  bool get isGrace => status == 'grace';
  bool get isEnded => status == 'ended';
  bool get isUnpaid => status == 'unpaid';

  /// Sales, stock and reports are closed.
  bool get isBlocked => isEnded || isUnpaid;

  /// Still working, but the paid time or free month ends within 7 days.
  bool isDueSoon(DateTime now) =>
      !isGrace &&
      !isBlocked &&
      endsAt != null &&
      !now.isBefore(endsAt!.subtract(const Duration(days: 7)));

  /// True when there is something to tell the owner. The pop-up after sign-in
  /// covers the whole free month; the bar shows less (see PackageBar).
  bool needsWarning(DateTime now) =>
      endsAt != null && (isFree || isGrace || isDueSoon(now));
}

/// A package to choose at sign-up (GET /packages). Prices and limits always
/// come from the server.
class PackageOffer {
  PackageOffer.fromJson(Map<String, dynamic> j)
      : id = _s(j['id']) ?? '',
        name = _s(j['name']) ?? '',
        pricePerMonth = _d(j['price_per_month']),
        currency = _s(j['currency']) ?? 'TZS',
        shops = _i(j['shops']),
        logins = _i(j['logins']),
        description = _s(j['description']) ?? '';

  final String id;
  final String name;
  final double pricePerMonth;
  final String currency;
  final int shops;

  /// Includes the owner.
  final int logins;
  final String description;
}

/// The reply of `POST /me/verification`: a code is on its way.
class CodeRequest {
  CodeRequest.fromJson(Map<String, dynamic> j)
      : id = _s(j['id']) ?? '',
        sentTo = _s(j['sent_to']) ?? '',
        resendIn = _in(j['resend_in']) ?? 60;

  final String id;

  /// Where the code went, partly hidden, e.g. "n***@example.com".
  final String sentTo;

  /// Seconds until another code can be asked for.
  final int resendIn;
}

/// Everything `GET /me` returns (and the sign-in response, minus the token).
class Me {
  Me.fromJson(Map<String, dynamic> j)
      : user = AppUser.fromJson(_m(j['user'])),
        permissions =
        ((j['permissions'] as List?) ?? const []).map((e) => '$e').toSet(),
        business = Business.fromJson(_m(j['business'])),
        package = j['package'] is Map
            ? TeentiPackage.fromJson(_m(j['package']))
            : null,
        shops = _l(j['shops']).map(Shop.fromJson).toList(),
        paymentMethods =
        _l(j['payment_methods']).map(Option.fromJson).toList(),
        mobileMoney = MobileMoney.fromJson(_m(j['mobile_money'])),
        canVerifyByEmail = j['verification'] is List &&
            (j['verification'] as List).contains('email');

  final AppUser user;
  final Set<String> permissions;
  final Business business;

  /// Null when there is nothing to pay: show no warning at all.
  final TeentiPackage? package;
  final List<Shop> shops;
  final List<Option> paymentMethods;
  final MobileMoney mobileMoney;

  /// The server can send codes by email, so the person can change their own
  /// email and phone, and a new password needs a code. False until the server
  /// has docs/verification-api.md.
  final bool canVerifyByEmail;

  /// Menus and buttons are built from permissions, never from the role name.
  bool can(String permission) => permissions.contains(permission);

  String paymentLabel(String value) => paymentMethods
      .firstWhere((o) => o.value == value,
      orElse: () => Option(value, _title(value)))
      .label;
}

// --------------------------------------------------------------- products

class Category {
  Category.fromJson(Map<String, dynamic> j)
      : id = _i(j['id']),
        name = _s(j['name']) ?? '',
        products = _i(j['products']);

  final int id;
  final String name;
  final int products;
}

class StockByShop {
  StockByShop.fromJson(Map<String, dynamic> j)
      : shopId = _i(j['shop_id']),
        shopName = _s(j['shop_name']) ?? '',
        qty = _d(j['qty']);

  final int shopId;
  final String shopName;
  final double qty;
}

class StockMove {
  StockMove.fromJson(Map<String, dynamic> j)
      : id = _i(j['id']),
        shopName = _s(j['shop_name']) ?? '',
        type = _s(j['type']) ?? '',
        qty = _d(j['qty']),
        unitCost = _dn(j['unit_cost']),
        note = _s(j['note']),
        userName = _s(j['user_name']),
        createdAt = _dt(j['created_at']);

  final int id;
  final String shopName;

  /// restock, sale, void, adjust, transfer_in, transfer_out
  final String type;

  /// Signed change: -2 for a sale of 2.
  final double qty;
  final double? unitCost;
  final String? note;
  final String? userName;
  final DateTime? createdAt;
}

class Product {
  Product.fromJson(Map<String, dynamic> j)
      : id = _i(j['id']),
        name = _s(j['name']) ?? '',
        sku = _s(j['sku']),
        category =
        j['category'] is Map ? Category.fromJson(_m(j['category'])) : null,
        unit = _s(j['unit']) ?? 'pcs',
        sellingPrice = _d(j['selling_price']),
        buyingPrice = _dn(j['buying_price']),
        vatExempt = j['vat_exempt'] == true,
        reorderLevel = _d(j['reorder_level']),
        archived = j['archived'] == true,
        stock = _d(j['stock']),
        stockStatus = _s(j['stock_status']) ?? 'in_stock',
        stockByShop = _l(j['stock_by_shop']).map(StockByShop.fromJson).toList(),
        recentMoves = j['recent_stock_moves'] is List
            ? _l(j['recent_stock_moves']).map(StockMove.fromJson).toList()
            : null;

  final int id;
  final String name;
  final String? sku;
  final Category? category;
  final String unit;
  final double sellingPrice;

  /// Only present when the person has `costs.view`.
  final double? buyingPrice;
  final bool vatExempt;
  final double reorderLevel;
  final bool archived;

  /// Stock in the shop that was asked for (or all shops if none was given).
  final double stock;

  /// in_stock, low_stock or out_of_stock
  final String stockStatus;
  final List<StockByShop> stockByShop;

  /// Only present on GET /products/{id}, for people with `stock.edit`.
  final List<StockMove>? recentMoves;

  bool get outOfStock => stockStatus == 'out_of_stock' || stock <= 0;
  bool get lowStock => stockStatus == 'low_stock';
}

// ------------------------------------------------------------------- cart

class CartLine {
  CartLine(this.product, this.qty, {this.unitPrice});

  final Product product;
  double qty;

  /// Only used by people with `products.edit`. Null = the listed price.
  double? unitPrice;

  double get price => unitPrice ?? product.sellingPrice;
  double get total => price * qty;

  Map<String, dynamic> toJson() => {
    'product_id': product.id,
    'qty': qty,
    if (unitPrice != null) 'unit_price': unitPrice,
  };
}

// ------------------------------------------------------------------ sales

class QuoteItem {
  QuoteItem.fromJson(Map<String, dynamic> j)
      : productId = _i(j['product_id']),
        name = _s(j['name']) ?? '',
        unit = _s(j['unit']) ?? '',
        qty = _d(j['qty']),
        unitPrice = _d(j['unit_price']),
        vatExempt = j['vat_exempt'] == true,
        lineTotal = _d(j['line_total']);

  final int productId;
  final String name;
  final String unit;
  final double qty;
  final double unitPrice;
  final bool vatExempt;
  final double lineTotal;
}

/// The server's answer to "what would this cart cost?". Show these numbers;
/// never work out totals or VAT in the app.
class Quote {
  Quote.fromJson(Map<String, dynamic> j)
      : items = _l(j['items']).map(QuoteItem.fromJson).toList(),
        subtotal = _d(j['subtotal']),
        vatTotal = _d(j['vat_total']),
        total = _d(j['total']),
        change = _dn(j['change']),
        priceChanges = j['price_changes'] is List
            ? (j['price_changes'] as List)
            : const [],
        customerPays = _dn(_m(j['mobile_money'])['customer_pays']),
        fee = _dn(_m(j['mobile_money'])['fee']),
        feePaidBy = _s(_m(j['mobile_money'])['fee_paid_by']),
        businessReceives = _dn(_m(j['mobile_money'])['business_receives']);

  final List<QuoteItem> items;

  /// Without VAT.
  final double subtotal;
  final double vatTotal;

  /// What the customer pays.
  final double total;
  final double? change;
  final List<dynamic> priceChanges;

  /// What happens if the customer pays by mobile money through Teenti.
  final double? customerPays;
  final double? fee;
  final String? feePaidBy;
  final double? businessReceives;
}

class SaleItem {
  SaleItem.fromJson(Map<String, dynamic> j)
      : productId = _i(j['product_id']),
        name = _s(j['name']) ?? '',
        unit = _s(j['unit']) ?? '',
        qty = _d(j['qty']),
        unitPrice = _d(j['unit_price']),
        vatExempt = j['vat_exempt'] == true,
        lineTotal = _d(j['line_total']);

  final int productId;
  final String name;
  final String unit;
  final double qty;
  final double unitPrice;
  final bool vatExempt;
  final double lineTotal;
}

class CustomerInfo {
  CustomerInfo.fromJson(Map<String, dynamic> j)
      : name = _s(j['name']),
        phone = _s(j['phone']),
        tin = _s(j['tin']);

  final String? name;
  final String? phone;
  final String? tin;

  bool get isEmpty =>
      (name ?? '').isEmpty && (phone ?? '').isEmpty && (tin ?? '').isEmpty;
}

/// A full sale: the same object comes from POST /sales and GET /sales/{id},
/// so it can be printed straight away.
class Sale {
  Sale.fromJson(Map<String, dynamic> j)
      : id = _i(j['id']),
        receiptNo = _s(j['receipt_no']) ?? '',
        status = _s(j['status']) ?? 'completed',
        createdAt = _dt(j['created_at']) ?? DateTime.now().toUtc(),
        shop = j['shop'] is Map ? Shop.fromJson(_m(j['shop'])) : null,
        seller = _s(j['seller']),
        customer = CustomerInfo.fromJson(_m(j['customer'])),
        paymentMethod = _s(j['payment_method']) ?? 'cash',
        subtotal = _d(j['subtotal']),
        vatRate = _d(j['vat_rate']),
        vatTotal = _d(j['vat_total']),
        total = _d(j['total']),
        amountPaid = _dn(j['amount_paid']),
        change = _dn(j['change']),
        costTotal = _dn(j['cost_total']),
        profit = _dn(j['profit']),
        note = _s(j['note']),
        voidedAt = _dt(j['voided_at']),
        voidedReason = _s(j['voided_reason']),
        receiptUrl = _s(j['receipt_url']),
        business = Business.fromJson(_m(j['business'])),
        items = _l(j['items']).map(SaleItem.fromJson).toList();

  final int id;
  final String receiptNo;

  /// completed or voided
  final String status;
  final DateTime createdAt;
  final Shop? shop;
  final String? seller;
  final CustomerInfo customer;
  final String paymentMethod;
  final double subtotal;
  final double vatRate;
  final double vatTotal;
  final double total;
  final double? amountPaid;
  final double? change;

  /// Only with `costs.view`.
  final double? costTotal;
  final double? profit;
  final String? note;
  final DateTime? voidedAt;
  final String? voidedReason;
  final String? receiptUrl;
  final Business business;
  final List<SaleItem> items;

  bool get isVoided => status == 'voided';
}

/// One row of GET /sales.
class SaleSummary {
  SaleSummary.fromJson(Map<String, dynamic> j)
      : id = _i(j['id']),
        receiptNo = _s(j['receipt_no']) ?? '',
        createdAt = _dt(j['created_at']) ?? DateTime.now().toUtc(),
        shopName = _s(j['shop_name']),
        customerName = _s(j['customer_name']),
        paymentMethod = _s(j['payment_method']) ?? '',
        total = _d(j['total']),
        vatTotal = _d(j['vat_total']),
        profit = _dn(j['profit']),
        status = _s(j['status']) ?? 'completed',
        itemCount = _i(j['items']),
        seller = _s(j['seller']);

  final int id;
  final String receiptNo;
  final DateTime createdAt;
  final String? shopName;
  final String? customerName;
  final String paymentMethod;
  final double total;
  final double vatTotal;
  final double? profit;
  final String status;
  final int itemCount;
  final String? seller;

  bool get isVoided => status == 'voided';
}

// ------------------------------------------------------------ mobile money

class Payment {
  const Payment({
    required this.id,
    required this.status,
    required this.message,
    required this.phone,
    required this.network,
    this.networkLabel,
    required this.amount,
    required this.fee,
    this.feePaidBy,
    required this.businessReceives,
    this.networkReceipt,
    this.saleId,
    this.receiptNo,
    this.shopId,
  });

  factory Payment.fromJson(Map<String, dynamic> j) => Payment(
    id: _s(j['id']) ?? '',
    status: _s(j['status']) ?? 'pending',
    message: _s(j['message']) ?? '',
    phone: _s(j['phone']) ?? '',
    network: _s(j['network']) ?? '',
    networkLabel: _s(j['network_label']),
    amount: _d(j['amount']),
    fee: _d(j['fee']),
    feePaidBy: _s(j['fee_paid_by']),
    businessReceives: _d(j['business_receives']),
    networkReceipt: _s(j['network_receipt']),
    saleId: _in(j['sale_id']),
    receiptNo: _s(j['receipt_no']),
    shopId: _in(j['shop_id']),
  );

  /// Text id such as "pay_3f9a...".
  final String id;

  /// pending, succeeded, failed or cancelled
  final String status;
  final String message;
  final String phone;
  final String network;
  final String? networkLabel;

  /// What is asked from the customer (includes the fee when the customer pays it).
  final double amount;
  final double fee;
  final String? feePaidBy;
  final double businessReceives;
  final String? networkReceipt;
  final int? saleId;
  final String? receiptNo;
  final int? shopId;

  bool get isPending => status == 'pending';
  bool get isSucceeded => status == 'succeeded';
  bool get isFailed => status == 'failed';
  bool get isCancelled => status == 'cancelled';

  Payment copyWith({String? status, String? message}) => Payment(
    id: id,
    status: status ?? this.status,
    message: message ?? this.message,
    phone: phone,
    network: network,
    networkLabel: networkLabel,
    amount: amount,
    fee: fee,
    feePaidBy: feePaidBy,
    businessReceives: businessReceives,
    networkReceipt: networkReceipt,
    saleId: saleId,
    receiptNo: receiptNo,
    shopId: shopId,
  );
}
