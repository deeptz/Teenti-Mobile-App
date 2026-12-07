import 'dart:async';

import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/format.dart';
import '../models/models.dart';
import '../services/app_state.dart';
import '../widgets/common.dart';
import 'receipt_screen.dart';

/// Waits for the customer to enter their PIN. Polls GET /payments/{id} every
/// 4 seconds while the payment is pending.
///
/// Pops with "ended" when the payment failed or was cancelled, so the Charge
/// screen knows to use a new Idempotency-Key for the next attempt.
class PaymentWaitScreen extends StatefulWidget {
  const PaymentWaitScreen({super.key, required this.payment});

  final Payment payment;

  @override
  State<PaymentWaitScreen> createState() => _PaymentWaitScreenState();
}

class _PaymentWaitScreenState extends State<PaymentWaitScreen> {
  late Payment _p = widget.payment;
  Timer? _timer;
  bool _polling = false;
  bool _stopping = false;

  @override
  void initState() {
    super.initState();
    _startTimer();
    // If the payment is already settled, handle it straight away.
    WidgetsBinding.instance.addPostFrameCallback((_) => _poll());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 4), (_) => _poll());
  }

  /// "succeeded" with no sale_id yet means the sale is still being written:
  /// keep polling until sale_id is set.
  bool get _waiting =>
      _p.isPending || (_p.isSucceeded && _p.saleId == null);

  Future<void> _poll() async {
    if (_polling || !mounted || !_waiting) return;
    _polling = true;
    try {
      final p = await api.payment(_p.id);
      if (!mounted) return;
      setState(() => _p = p);
      if (p.isSucceeded && p.saleId != null) {
        await _openReceipt(p.saleId!);
      } else if (p.isFailed || p.isCancelled) {
        _timer?.cancel();
      }
    } on ApiException catch (_) {
      // No signal for a moment: try again on the next poll.
    } finally {
      _polling = false;
    }
  }

  Future<void> _openReceipt(int saleId) async {
    _timer?.cancel();
    try {
      final sale = await api.sale(saleId);
      if (!mounted) return;
      appState.clearCart();
      unawaited(appState.loadProducts());
      showReceiptAfterSale(Navigator.of(context), sale);
    } on ApiException catch (e) {
      if (!mounted) return;
      toast(context, e.message);
      _startTimer(); // try again on the next poll
    }
  }

  Future<void> _stop() async {
    setState(() => _stopping = true);
    try {
      await api.cancelPayment(_p.id);
      _timer?.cancel();
      if (mounted) setState(() => _p = _p.copyWith(status: 'cancelled'));
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message);
    } finally {
      if (mounted) setState(() => _stopping = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = _p;

    Widget content;
    if (_waiting) {
      content = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 24),
          Text(
            p.isSucceeded
                ? 'Payment received. Recording the sale…'
                : 'Waiting for the customer to enter their PIN…',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text('${p.networkLabel ?? p.network} · ${p.phone}'),
          Text(money(p.amount),
              style: theme.textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 24),
          if (p.isPending)
            OutlinedButton(
              onPressed: _stopping ? null : _stop,
              child: const Text('Stop waiting'),
            ),
        ],
      );
    } else if (p.isCancelled) {
      content = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.cancel_outlined, size: 48),
          const SizedBox(height: 16),
          Text('Stopped waiting', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          // The prompt on the customer's phone can't be withdrawn.
          const Text(
            'If the customer still pays, the sale will be recorded automatically.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () => Navigator.of(context).pop('ended'),
            child: const Text('Back'),
          ),
        ],
      );
    } else {
      // failed
      content = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.error_outline, size: 48, color: theme.colorScheme.error),
          const SizedBox(height: 16),
          Text('Payment failed', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(p.message, textAlign: TextAlign.center),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () => Navigator.of(context).pop('ended'),
            child: const Text('Try again or use another method'),
          ),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Mobile money')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: content,
        ),
      ),
    );
  }
}
