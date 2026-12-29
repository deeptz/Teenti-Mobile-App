import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:uuid/uuid.dart';

import '../core/api_client.dart';
import '../core/format.dart';
import '../models/models.dart';
import '../services/app_state.dart';
import '../widgets/common.dart';
import 'payment_wait_screen.dart';
import 'receipt_screen.dart';

/// Review the cart with the SERVER's totals (POST /sales/quote), pick how the
/// customer pays, then record the sale (POST /sales) or send a mobile money
/// prompt (POST /payments).
class ChargeScreen extends StatefulWidget {
  const ChargeScreen({super.key});

  @override
  State<ChargeScreen> createState() => _ChargeScreenState();
}

class _ChargeScreenState extends State<ChargeScreen> {
  final _amount = TextEditingController();
  final _custName = TextEditingController();
  final _custPhone = TextEditingController();
  final _custTin = TextEditingController();
  final _note = TextEditingController();
  final _mmPhone = TextEditingController();

  Quote? _quote;
  String? _quoteError;
  bool _loadingQuote = true;
  double? _quotedPaid; // the amount_paid the current quote was worked out with

  late String _method;
  bool _prompt = false; // mobile money: send a prompt through Teenti
  String? _network;

  bool _busy = false;
  String? _idemKey;
  Timer? _debounce;

  // Kept, because this screen is still drawn for a moment while signing out.
  late Me _lastMe = appState.me!;
  Me get _me => _lastMe = appState.me ?? _lastMe;

  @override
  void initState() {
    super.initState();
    final values = _me.paymentMethods.map((o) => o.value).toList();
    _method = values.isEmpty || values.contains('cash') ? 'cash' : values.first;
    _prompt = _me.mobileMoney.enabled;
    _loadQuote();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _amount.dispose();
    _custName.dispose();
    _custPhone.dispose();
    _custTin.dispose();
    _note.dispose();
    _mmPhone.dispose();
    super.dispose();
  }

  // ----------------------------------------------------------- the quote

  Future<void> _loadQuote({double? amountPaid}) async {
    setState(() {
      _loadingQuote = true;
      _quoteError = null;
    });
    try {
      final q = await api.quote(
          appState.cartBody(method: _method, amountPaid: amountPaid));
      if (!mounted) return;
      setState(() {
        _quote = q;
        _quotedPaid = amountPaid;
        _loadingQuote = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _quoteError = e.message;
        _loadingQuote = false;
      });
    }
  }

  double? _paid() => double.tryParse(_amount.text.replaceAll(',', '').trim());

  void _onAmountChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 600), () {
      final paid = _paid();
      final q = _quote;
      if (paid != null && q != null && paid >= q.total) {
        _loadQuote(amountPaid: paid); // the server works out the change
      } else if (mounted) {
        setState(() {});
      }
    });
  }

  void _setCashChip(double value) {
    HapticFeedback.selectionClick();
    _amount.text = value.toStringAsFixed(0);
    _onAmountChanged(_amount.text);
  }

  // ------------------------------------------------------------ charging

  Map<String, dynamic> _customer() {
    final m = <String, dynamic>{};
    if (_custName.text.trim().isNotEmpty) m['name'] = _custName.text.trim();
    if (_custPhone.text.trim().isNotEmpty) m['phone'] = _custPhone.text.trim();
    if (_custTin.text.trim().isNotEmpty) m['tin'] = _custTin.text.trim();
    return m;
  }

  String? _validate() {
    final q = _quote;
    if (q == null) return 'Wait for the totals to load.';
    final tin = _custTin.text.trim();
    if (tin.isNotEmpty && digitsOnly(tin).length != 9) {
      return 'The customer TIN must have 9 digits.';
    }
    if (_method == 'cash') {
      final paid = _paid();
      if (paid != null && paid < q.total) {
        return 'The amount received is less than the total.';
      }
    }
    if (_method == 'mobile_money' && _prompt) {
      if (digitsOnly(_mmPhone.text).length < 9) {
        return "Enter the customer's phone number.";
      }
      if (_network == null) return 'Choose the mobile money network.';
      final pays = q.customerPays ?? q.total;
      if (pays > _me.mobileMoney.maxAmount) {
        return 'Mobile money payments are limited to ${money(_me.mobileMoney.maxAmount)}.';
      }
    }
    return null;
  }

  Future<void> _charge() async {
    if (_busy) return;
    final problem = _validate();
    if (problem != null) {
      toast(context, problem);
      return;
    }

    HapticFeedback.mediumImpact();
    setState(() => _busy = true);
    // One new key for each sale the cashier confirms. The SAME key is used
    // for every retry, so the server can never record it twice.
    _idemKey ??= const Uuid().v4();
    try {
      if (_method == 'mobile_money' && _prompt) {
        await _sendPrompt();
      } else {
        await _recordSale();
      }
    } on ApiException catch (e) {
      // A definite "no" (4xx): nothing was saved, so use a new key next time.
      // Connection problems, server errors and 409 keep the same key. So does
      // 402 (package not paid): an earlier try that got no reply may have been
      // recorded, and the sale is sent again when access is back.
      if (e.status >= 400 &&
          e.status < 500 &&
          e.status != 409 &&
          !e.isPackageUnpaid) {
        _idemKey = null;
      }
      if (mounted) toast(context, e.message);
    } catch (_) {
      if (mounted) toast(context, 'Something went wrong. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _recordSale() async {
    final sale = await api.createSale(
      appState.cartBody(
        method: _method,
        amountPaid: _method == 'cash' ? _paid() : null,
        customer: _customer(),
        note: _note.text,
      ),
      _idemKey!,
    );
    appState.clearCart();
    unawaited(appState.loadProducts()); // refresh stock after each sale
    if (!mounted) return;
    showReceiptAfterSale(Navigator.of(context), sale);
  }

  Future<void> _sendPrompt() async {
    final payment = await api.createPayment({
      'sale': appState.cartBody(customer: _customer(), note: _note.text),
      'phone': _mmPhone.text.trim(),
      'network': _network,
    }, _idemKey!);
    if (!mounted) return;
    final result = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
          builder: (_) => PaymentWaitScreen(payment: payment)),
    );
    // The payment attempt is over (failed / cancelled): next time use a new key.
    if (result == 'ended') _idemKey = null;
  }

  // ------------------------------------------------------------------ UI

  @override
  Widget build(BuildContext context) {
    final methods = _me.paymentMethods.isEmpty
        ? const [Option('cash', 'Cash')]
        : _me.paymentMethods;
    final mm = _me.mobileMoney;
    final q = _quote;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Charge', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: q == null
          ? (_loadingQuote
              ? const Spinner()
              : ErrorView(
                  message: _quoteError ?? 'Could not load the totals.',
                  onRetry: _loadQuote))
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
              children: [
                _hugeTotalHeader(context, q),
                if (_quoteError != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      _quoteError!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                if (q.priceChanges.isNotEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text('Some prices were changed to the listed price.'),
                  ),
                const SectionTitle('Payment method'),
                _paymentMethodCards(methods),
                const SizedBox(height: 16),
                if (_method == 'cash') _cashSection(context, q),
                if (_method == 'mobile_money')
                  _mobileMoneySection(context, q, mm),
                const SizedBox(height: 16),
                Card(
                  elevation: 0,
                  color: Theme.of(context).colorScheme.surfaceContainerLow,
                  child: ExpansionTile(
                    shape: Border.all(color: Colors.transparent),
                    title: const Text(
                      'Customer & Note (optional)',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        child: Column(
                          children: [
                            TextField(
                              controller: _custName,
                              decoration: const InputDecoration(
                                labelText: 'Customer name',
                                prefixIcon: Icon(Icons.person_outline_rounded),
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _custPhone,
                              keyboardType: TextInputType.phone,
                              decoration: const InputDecoration(
                                labelText: 'Customer phone',
                                helperText:
                                    'With a phone number the customer is saved.',
                                prefixIcon: Icon(Icons.phone_outlined),
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _custTin,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Customer TIN (9 digits)',
                                prefixIcon: Icon(Icons.badge_outlined),
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _note,
                              maxLength: 500,
                              decoration: const InputDecoration(
                                labelText: 'Note',
                                prefixIcon: Icon(Icons.note_outlined),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
      bottomSheet: q != null
          ? Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 12,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: SafeArea(
                child: FilledButton(
                  onPressed: _busy ? null : _charge,
                  child: _busy
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          _method == 'mobile_money' && _prompt
                              ? 'Send payment request'
                              : 'Charge ${money(q.total)}',
                        ),
                ),
              ),
            )
          : null,
    );
  }

  Widget _hugeTotalHeader(BuildContext context, Quote q) {
    final theme = Theme.of(context);
    final vat = _me.business.vatRegistered;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Text(
            'TOTAL AMOUNT DUE',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.onPrimaryContainer.withValues(alpha: 0.7),
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              money(q.total),
              style: theme.textTheme.headlineLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: theme.colorScheme.onPrimaryContainer,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _headerStat(
                context,
                'Items',
                '${q.items.length}',
              ),
              if (vat) ...[
                _headerStat(
                  context,
                  'Subtotal',
                  money(q.subtotal),
                ),
                _headerStat(
                  context,
                  'VAT',
                  money(q.vatTotal),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _headerStat(BuildContext context, String label, String value) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: theme.colorScheme.onPrimaryContainer.withValues(alpha: 0.7),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.onPrimaryContainer,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }

  Widget _paymentMethodCards(List<Option> methods) {
    final theme = Theme.of(context);

    IconData getIcon(String value) => switch (value) {
          'cash' => Icons.payments_rounded,
          'mobile_money' => Icons.phone_android_rounded,
          'card' => Icons.credit_card_rounded,
          _ => Icons.account_balance_wallet_rounded,
        };

    return Row(
      children: [
        for (final o in methods)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(right: 8),
              child: InkWell(
                onTap: _busy
                    ? null
                    : () {
                        HapticFeedback.selectionClick();
                        setState(() => _method = o.value);
                      },
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: _method == o.value
                        ? theme.colorScheme.primary
                        : theme.colorScheme.surfaceContainerHighest
                            .withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _method == o.value
                          ? theme.colorScheme.primary
                          : Colors.grey.shade300,
                      width: 2,
                    ),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        getIcon(o.value),
                        color: _method == o.value
                            ? Colors.white
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        o.label,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: _method == o.value
                              ? Colors.white
                              : theme.colorScheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _cashSection(BuildContext context, Quote q) {
    final paid = _paid();
    final short = paid != null && paid < q.total;
    final change = (paid != null && _quotedPaid == paid) ? q.change : null;
    final theme = Theme.of(context);

    final denominations = <double>{
      q.total,
      if (q.total < 2000) 2000,
      if (q.total < 5000) 5000,
      if (q.total < 10000) 10000,
      if (q.total < 20000) 20000,
      if (q.total < 50000) 50000,
    }.toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Quick Cash Chips',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final val in denominations)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ActionChip(
                    label: Text(
                      val == q.total ? 'Exact (${money(val)})' : money(val),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    onPressed: () => _setCashChip(val),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _amount,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: _onAmountChanged,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
          decoration: const InputDecoration(
            labelText: 'Cash received (optional)',
            prefixText: 'TZS ',
            prefixStyle: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
        ),
        if (short)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              children: [
                Icon(Icons.warning_amber_rounded,
                    size: 18, color: theme.colorScheme.error),
                const SizedBox(width: 6),
                Text(
                  'Less than the total.',
                  style: TextStyle(
                    color: theme.colorScheme.error,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        if (change != null)
          Container(
            margin: const EdgeInsets.only(top: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.green.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.green.shade200),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'CHANGE TO RETURN',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.green.shade900,
                  ),
                ),
                Text(
                  money(change),
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.green.shade900,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _mobileMoneySection(BuildContext context, Quote q, MobileMoney mm) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (mm.enabled)
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(
                value: true,
                label: Text('Send prompt'),
                icon: Icon(Icons.send_rounded),
              ),
              ButtonSegment(
                value: false,
                label: Text('Already paid'),
                icon: Icon(Icons.check_circle_outline_rounded),
              ),
            ],
            selected: {_prompt},
            onSelectionChanged: (s) {
              HapticFeedback.selectionClick();
              setState(() => _prompt = s.first);
            },
          ),
        const SizedBox(height: 12),
        if (!_prompt || !mm.enabled)
          Card(
            elevation: 0,
            color: Theme.of(context).colorScheme.surfaceContainerLow,
            child: const Padding(
              padding: EdgeInsets.all(14),
              child: Text(
                'Use this when the customer already paid outside Teenti (for example to the shop\'s own Lipa number). The sale is recorded as mobile money.',
              ),
            ),
          )
        else ...[
          TextField(
            controller: _mmPhone,
            keyboardType: TextInputType.phone,
            onChanged: (v) {
              final g = guessNetwork(v);
              if (g != null &&
                  mm.networks.any((n) => n.value == g) &&
                  g != _network) {
                setState(() => _network = g);
              }
            },
            decoration: const InputDecoration(
              labelText: "Customer's phone number",
              hintText: '0712 345 678',
              prefixIcon: Icon(Icons.phone_iphone_rounded),
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Network (confirm with customer)',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final n in mm.networks)
                ChoiceChip(
                  label: Text(n.label),
                  selected: _network == n.value,
                  onSelected: (_) {
                    HapticFeedback.selectionClick();
                    setState(() => _network = n.value);
                  },
                ),
            ],
          ),
          if (q.customerPays != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context)
                    .colorScheme
                    .secondaryContainer
                    .withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                mm.feePaidBy == 'customer'
                    ? 'The customer pays ${money(q.customerPays!)} (includes a ${money(q.fee ?? 0)} fee).'
                    : 'The customer pays ${money(q.customerPays!)}. Fee ${money(q.fee ?? 0)} is paid by the business; you receive ${money(q.businessReceives ?? 0)}.',
                style: const TextStyle(fontSize: 13),
              ),
            ),
          ],
        ],
      ],
    );
  }
}
