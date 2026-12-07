import 'dart:async';

import 'package:flutter/material.dart';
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

  Me get _me => appState.me!;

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
      // Connection problems, server errors and 409 keep the same key.
      if (e.status >= 400 && e.status < 500 && e.status != 409) {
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
      appBar: AppBar(title: const Text('Charge')),
      body: q == null
          ? (_loadingQuote
          ? const Spinner()
          : ErrorView(
          message: _quoteError ?? 'Could not load the totals.',
          onRetry: _loadQuote))
          : ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _summary(context, q),
          if (_quoteError != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_quoteError!,
                  style: TextStyle(
                      color: Theme.of(context).colorScheme.error)),
            ),
          if (q.priceChanges.isNotEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                  'Some prices were changed to the listed price.'),
            ),
          const SectionTitle('Payment method'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final o in methods)
                ChoiceChip(
                  label: Text(o.label),
                  selected: _method == o.value,
                  onSelected: _busy
                      ? null
                      : (_) => setState(() => _method = o.value),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (_method == 'cash') _cashSection(context, q),
          if (_method == 'mobile_money') _mobileMoneySection(context, q, mm),
          const SizedBox(height: 8),
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: const Text('Customer and note (optional)'),
            children: [
              TextField(
                controller: _custName,
                decoration:
                const InputDecoration(labelText: 'Customer name'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _custPhone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                    labelText: 'Customer phone',
                    helperText: 'With a phone number the customer is saved.'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _custTin,
                keyboardType: TextInputType.number,
                decoration:
                const InputDecoration(labelText: 'Customer TIN (9 digits)'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _note,
                maxLength: 500,
                decoration: const InputDecoration(labelText: 'Note'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Disabled while sending, so "Charge" can't be tapped twice.
          FilledButton(
            onPressed: _busy ? null : _charge,
            child: _busy
                ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2))
                : Text(_method == 'mobile_money' && _prompt
                ? 'Send payment request'
                : 'Charge ${money(q.total)}'),
          ),
        ],
      ),
    );
  }

  Widget _summary(BuildContext context, Quote q) {
    final t = Theme.of(context).textTheme;
    final vat = _me.business.vatRegistered;
    Widget row(String a, String b, {TextStyle? style}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(child: Text(a, style: style)),
          Text(b, style: style),
        ],
      ),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            for (final i in q.items)
              row(
                '${qtyText(i.qty)} × ${i.name}${vat && i.vatExempt ? ' *' : ''}',
                money(i.lineTotal),
              ),
            const Divider(height: 24),
            if (vat) ...[
              row('Subtotal (excl. VAT)', money(q.subtotal)),
              row('VAT', money(q.vatTotal)),
              const SizedBox(height: 4),
            ],
            row('TOTAL', money(q.total),
                style: t.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Widget _cashSection(BuildContext context, Quote q) {
    final paid = _paid();
    final short = paid != null && paid < q.total;
    // Change comes from the server, only when it was worked out for this amount.
    final change = (paid != null && _quotedPaid == paid) ? q.change : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _amount,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: _onAmountChanged,
          decoration: const InputDecoration(
              labelText: 'Cash received (optional)', prefixText: 'TZS '),
        ),
        if (short)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text('Less than the total.',
                style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ),
        if (change != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text('Change: ${money(change)}',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold)),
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
              ButtonSegment(value: true, label: Text('Send prompt')),
              ButtonSegment(value: false, label: Text('Already paid')),
            ],
            selected: {_prompt},
            onSelectionChanged: (s) => setState(() => _prompt = s.first),
          ),
        const SizedBox(height: 8),
        if (!_prompt || !mm.enabled)
          const Text(
              'Use this when the customer already paid outside Teenti (for example to the shop\'s own Lipa number). The sale is recorded as mobile money.')
        else ...[
          TextField(
            controller: _mmPhone,
            keyboardType: TextInputType.phone,
            onChanged: (v) {
              // Suggest the network from the number, but let the cashier change it.
              final g = guessNetwork(v);
              if (g != null &&
                  mm.networks.any((n) => n.value == g) &&
                  g != _network) {
                setState(() => _network = g);
              }
            },
            decoration: const InputDecoration(
                labelText: "Customer's phone number", hintText: '0712 345 678'),
          ),
          const SizedBox(height: 12),
          const Text('Network (confirm with the customer)'),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final n in mm.networks)
                ChoiceChip(
                  label: Text(n.label),
                  selected: _network == n.value,
                  onSelected: (_) => setState(() => _network = n.value),
                ),
            ],
          ),
          if (q.customerPays != null) ...[
            const SizedBox(height: 12),
            Text(
              mm.feePaidBy == 'customer'
                  ? 'The customer pays ${money(q.customerPays!)} (includes a ${money(q.fee ?? 0)} fee).'
                  : 'The customer pays ${money(q.customerPays!)}. Fee ${money(q.fee ?? 0)} is paid by the business; you receive ${money(q.businessReceives ?? 0)}.',
            ),
          ],
        ],
      ],
    );
  }
}
