import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:uuid/uuid.dart';

import '../core/api_client.dart';
import '../core/format.dart';
import '../core/i18n.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/app_state.dart';
import '../widgets/common.dart';
import '../widgets/customer_fields.dart';
import 'payment_wait_screen.dart';
import 'receipt_screen.dart';

/// Opens the payment drawer. It closes only with its own X (or Back), never by
/// a stray tap or swipe: a retry must reuse the same Idempotency-Key, which is
/// lost when the drawer closes.
Future<void> showPaymentSheet(BuildContext context) =>
    showAppBottomSheet<void>(
      context: context,
      dismissible: false,
      builder: (_) => const PaymentSheet(),
    );

/// Review the cart with the SERVER's totals (POST /sales/quote), pick how the
/// customer pays, then record the sale (POST /sales) or send a mobile money
/// prompt (POST /payments).
class PaymentSheet extends StatefulWidget {
  const PaymentSheet({super.key});

  @override
  State<PaymentSheet> createState() => _PaymentSheetState();
}

class _PaymentSheetState extends State<PaymentSheet> {
  final _mmPhone = TextEditingController();
  final _custName = TextEditingController();
  final _custPhone = TextEditingController();
  final _custTin = TextEditingController();
  final _note = TextEditingController();

  Quote? _quote;
  String? _quoteError;
  bool _loadingQuote = true;

  late String _method;
  bool _prompt = false; // mobile money: send a prompt through Teenti
  String? _network;
  String? _detected; // the network the phone number's prefix belongs to

  bool _busy = false;
  String? _error; // shown in the drawer: a snack bar would be hidden behind it
  String? _idemKey;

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
    _mmPhone.dispose();
    _custName.dispose();
    _custPhone.dispose();
    _custTin.dispose();
    _note.dispose();
    super.dispose();
  }

  // ----------------------------------------------------------- the quote

  Future<void> _loadQuote() async {
    setState(() {
      _loadingQuote = true;
      _quoteError = null;
    });
    try {
      final q = await api.quote(appState.cartBody(method: _method));
      if (!mounted) return;
      setState(() {
        _quote = q;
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

  // ------------------------------------------------------------ charging

  Map<String, dynamic> _customer() => {
        for (final (key, field) in [
          ('name', _custName),
          ('phone', _custPhone),
          ('tin', _custTin),
        ])
          if (field.text.trim().isNotEmpty) key: field.text.trim(),
      };

  String? _validate() {
    final q = _quote;
    if (q == null) return 'Wait for the totals to load.';
    final tin = _custTin.text.trim();
    if (tin.isNotEmpty && digitsOnly(tin).length != 9) {
      return tr('The customer TIN must have 9 digits.');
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
      setState(() => _error = problem);
      return;
    }

    HapticFeedback.mediumImpact();
    setState(() {
      _busy = true;
      _error = null;
    });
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
      // The package screen already shows its own message in full.
      if (mounted && !e.isPackageUnpaid) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Something went wrong. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _recordSale() async {
    final sale = await api.createSale(
      appState.cartBody(
        method: _method,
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
    final theme = Theme.of(context);
    final q = _quote;

    return PopScope(
      canPop: !_busy,
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 4, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(tr('Payment'), style: theme.textTheme.titleLarge),
                  ),
                  IconButton(
                    tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                    icon: const Icon(Icons.close_rounded),
                    onPressed: _busy ? null : () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: q == null
                    ? (_loadingQuote
                        ? const Padding(
                            padding: EdgeInsets.all(48),
                            child: Spinner(),
                          )
                        : ErrorView(
                            message:
                                _quoteError ?? 'Could not load the totals.',
                            onRetry: _loadQuote))
                    : _form(context, q),
              ),
            ),
            if (q != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Semantics(
                          liveRegion: true,
                          child: Text(
                            _error!,
                            style: theme.textTheme.bodyMedium
                                ?.copyWith(color: theme.colorScheme.error),
                          ),
                        ),
                      ),
                    FilledButton(
                      // The main button of the sale is larger than the others.
                      style: FilledButton.styleFrom(
                        textStyle: theme.textTheme.titleMedium,
                      ),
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
                                  ? tr('Send payment request')
                                  : tr('Confirm payment'),
                            ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _form(BuildContext context, Quote q) {
    final theme = Theme.of(context);
    final methods = _me.paymentMethods.isEmpty
        ? const [Option('cash', 'Cash')]
        : _me.paymentMethods;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _MethodField(
          methods: methods,
          selected: _method,
          enabled: !_busy,
          onSelected: (value) => setState(() {
            _method = value;
            _error = null;
          }),
        ),
        const SizedBox(height: 16),
        // Looks like the other fields, but the amount comes from the order.
        InputDecorator(
          decoration: InputDecoration(
            labelText: tr('Total amount'),
            helperText: _me.business.vatRegistered && q.vatTotal > 0
                ? 'Includes VAT ${money(q.vatTotal)}'
                : null,
            helperMaxLines: 2,
          ),
          child: Text(
            money(q.total),
            style: theme.textTheme.titleLarge?.tabular,
          ),
        ),
        if (_quoteError != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              _quoteError!,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: theme.colorScheme.error),
            ),
          ),
        if (q.priceChanges.isNotEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text('Some prices were changed to the listed price.'),
          ),
        if (_method == 'mobile_money') ...[
          const SizedBox(height: 16),
          _mobileMoneySection(context, q, _me.mobileMoney),
        ],
        const SizedBox(height: 16),
        _customerSection(theme),
      ],
    );
  }

  /// Folded, because most sales don't need it. The website has it too. The
  /// name and the note are on the receipt.
  Widget _customerSection(ThemeData theme) {
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        shape: const Border(), // no lines when it is open
        maintainState: true, // folding it keeps the customer chosen
        title: Text(
          tr('Customer & Note (optional)'),
          style: theme.textTheme.titleSmall,
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          const SizedBox(height: 8),
          CustomerFields(
            phone: _custPhone,
            name: _custName,
            tin: _custTin,
            enabled: !_busy,
          ),
          const SizedBox(height: 12),
          TextField(
            style: theme.textTheme.bodyMedium,
            controller: _note,
            enabled: !_busy,
            textCapitalization: TextCapitalization.sentences,
            maxLength: 500,
            decoration: InputDecoration(
              labelText: tr('Note'),
              counterText: '', // the limit is far away
              prefixIcon: const Icon(Icons.notes_rounded),
            ),
          ),
        ],
      ),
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
            style: Theme.of(context).textTheme.bodyMedium,
            controller: _mmPhone,
            keyboardType: TextInputType.phone,
            onChanged: (v) {
              final guess = guessNetwork(v);
              final found =
                  mm.networks.any((n) => n.value == guess) ? guess : null;
              // Only when the prefix changes, so the cashier's own choice stays
              // while the rest of the number is typed or corrected.
              if (found == _detected) return;
              setState(() => _network = _detected = found);
            },
            decoration: const InputDecoration(
              labelText: "Customer's phone number",
              hintText: '0712 345 678',
              prefixIcon: Icon(Icons.phone_iphone_rounded),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            _detected != null && _network == _detected
                ? 'Network (detected, tap to change)'
                : 'Network (confirm with customer)',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 8),
          _NetworkGrid(
            networks: mm.networks,
            selected: _network,
            enabled: !_busy,
            onSelected: (value) => setState(() {
              _network = value;
              _error = null;
            }),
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
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          ],
        ],
      ],
    );
  }
}

/// The payment method. It opens downwards inside its own outline and pushes the
/// rest of the form down, instead of floating over it.
class _MethodField extends StatefulWidget {
  const _MethodField({
    required this.methods,
    required this.selected,
    required this.onSelected,
    required this.enabled,
  });

  final List<Option> methods;
  final String selected;
  final ValueChanged<String> onSelected;
  final bool enabled;

  @override
  State<_MethodField> createState() => _MethodFieldState();
}

class _MethodFieldState extends State<_MethodField> {
  bool _open = false;

  static IconData _icon(String value) => switch (value) {
        'cash' => Icons.payments_rounded,
        'mobile_money' => Icons.phone_android_rounded,
        'card' => Icons.credit_card_rounded,
        _ => Icons.account_balance_wallet_rounded,
      };

  void _toggle() {
    HapticFeedback.selectionClick();
    setState(() => _open = !_open);
  }

  void _select(String value) {
    _toggle();
    widget.onSelected(value);
  }

  Widget _row(Option o, {Widget? trailing}) => Row(
        children: [
          Icon(_icon(o.value), size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              o.label,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          ?trailing,
        ],
      );

  @override
  Widget build(BuildContext context) {
    final open = _open && widget.enabled;
    final current = widget.methods.firstWhere(
      (o) => o.value == widget.selected,
      orElse: () => widget.methods.first,
    );

    return Semantics(
      button: true,
      expanded: open,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: widget.enabled ? _toggle : null,
        child: InputDecorator(
          isFocused: open,
          decoration: InputDecoration(
            labelText: tr('Payment method'),
            enabled: widget.enabled,
          ),
          child: AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeInOut,
            alignment: Alignment.topCenter,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _row(
                  current,
                  trailing: AnimatedRotation(
                    turns: open ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: const Icon(Icons.expand_more_rounded),
                  ),
                ),
                if (open) ...[
                  const SizedBox(height: 8),
                  for (final o in widget.methods)
                    Semantics(
                      button: true,
                      selected: o.value == widget.selected,
                      child: Material(
                        color: o.value == widget.selected
                            ? Theme.of(context)
                                .colorScheme
                                .primary
                                .withValues(alpha: 0.12)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: () => _select(o.value),
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 48),
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: Row(
                              children: [
                                // Every row keeps this space, so the names
                                // stay in line.
                                SizedBox(
                                  width: 28,
                                  child: o.value == widget.selected
                                      ? Align(
                                          alignment: Alignment.centerLeft,
                                          child: Icon(
                                            Icons.check_rounded,
                                            size: 20,
                                            color: Theme.of(context)
                                                .colorScheme
                                                .primary,
                                          ),
                                        )
                                      : null,
                                ),
                                Expanded(child: _row(o)),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The mobile money networks as equal tiles, two in a row, each with its logo.
class _NetworkGrid extends StatelessWidget {
  const _NetworkGrid({
    required this.networks,
    required this.selected,
    required this.onSelected,
    required this.enabled,
  });

  final List<Option> networks;
  final String? selected;
  final ValueChanged<String> onSelected;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < networks.length; i += 2) ...[
          if (i > 0) const SizedBox(height: 8),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _tile(context, networks[i])),
                const SizedBox(width: 8),
                Expanded(
                  child: i + 1 < networks.length
                      ? _tile(context, networks[i + 1])
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _tile(BuildContext context, Option n) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final on = n.value == selected;
    return Semantics(
      button: true,
      selected: on,
      child: Material(
        color: on ? scheme.primary.withValues(alpha: 0.12) : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: on ? scheme.primary : scheme.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled
              ? () {
                  HapticFeedback.selectionClick();
                  onSelected(n.value);
                }
              : null,
          child: Stack(
            // The row fills the tile, so it stays centred in a taller row.
            fit: StackFit.passthrough,
            children: [
              Container(
                constraints: const BoxConstraints(minHeight: 56),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: [
                    NetworkLogo(n.value),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(n.label, style: theme.textTheme.labelLarge),
                    ),
                  ],
                ),
              ),
              if (on)
                Positioned(
                  top: 4,
                  right: 4,
                  child: Icon(
                    Icons.check_circle_rounded,
                    size: 18,
                    color: scheme.primary,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
