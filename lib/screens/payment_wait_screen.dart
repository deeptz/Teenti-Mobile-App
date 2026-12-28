import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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

  /// "succeeded" with no sale_id yet means the sale is still being written.
  /// With a sale_id, the receipt is being opened. Neither is a failure.
  bool get _waiting => _p.isPending || _p.isSucceeded;

  Future<void> _poll() async {
    // While the package screen is up, don't ask. The payment may still go
    // through, so carry on by itself when access is back.
    if (_polling || !mounted || !_waiting || appState.packageBlocked) return;
    _polling = true;
    try {
      if (_p.isSucceeded && _p.saleId != null) {
        // Paid, but the receipt couldn't be loaded last time.
        await _openReceipt(_p.saleId!);
        return;
      }
      final p = await api.payment(_p.id);
      if (!mounted) return;
      setState(() => _p = p);
      if (p.isSucceeded && p.saleId != null) {
        await _openReceipt(p.saleId!);
      } else if (p.isFailed || p.isCancelled) {
        _timer?.cancel();
      }
    } on ApiException catch (_) {
      // No signal for a moment, or the package isn't paid. Neither says
      // anything about the payment: carry on with a later poll.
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
    HapticFeedback.selectionClick();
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
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer.withValues(alpha: 0.5),
              shape: BoxShape.circle,
            ),
            child: SizedBox(
              width: 56,
              height: 56,
              child: CircularProgressIndicator(
                strokeWidth: 3.5,
                color: theme.colorScheme.primary,
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            p.isSucceeded
                ? 'Payment received. Recording the sale…'
                : 'Waiting for customer PIN prompt…',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '${p.networkLabel ?? p.network} · ${p.phone}',
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            money(p.amount),
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: theme.colorScheme.primary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 28),
          _stepCard(
            context,
            icon: Icons.send_rounded,
            title: '1. Payment prompt sent',
            subtitle: 'Prompt requested on ${p.phone}',
            done: true,
          ),
          const SizedBox(height: 8),
          _stepCard(
            context,
            icon: Icons.touch_app_rounded,
            title: '2. Customer enters M-Pesa / Money PIN',
            subtitle: 'Ask the customer to confirm on their phone',
            active: !p.isSucceeded,
            done: p.isSucceeded,
          ),
          const SizedBox(height: 8),
          _stepCard(
            context,
            icon: Icons.receipt_rounded,
            title: '3. Generating receipt',
            subtitle: 'Finalizing sale record',
            active: p.isSucceeded,
          ),
          const SizedBox(height: 32),
          if (p.isPending)
            OutlinedButton.icon(
              onPressed: _stopping ? null : _stop,
              icon: _stopping
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.stop_circle_outlined),
              label: const Text('Stop waiting'),
            ),
        ],
      );
    } else if (p.isCancelled) {
      content = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.cancel_outlined,
              size: 56,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Stopped waiting',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'If the customer still pays, the sale will be recorded automatically.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 32),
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
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: theme.colorScheme.errorContainer,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.error_outline_rounded,
              size: 56,
              color: theme.colorScheme.error,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Payment failed',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.error,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            p.message,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 32),
          FilledButton(
            onPressed: () => Navigator.of(context).pop('ended'),
            child: const Text('Try again or use another method'),
          ),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mobile Money', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: content,
            ),
          ),
        ),
      ),
    );
  }

  Widget _stepCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    bool done = false,
    bool active = false,
  }) {
    final theme = Theme.of(context);
    final color = done
        ? Colors.green.shade700
        : active
            ? theme.colorScheme.primary
            : theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.4);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: active
            ? theme.colorScheme.primaryContainer.withValues(alpha: 0.3)
            : theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: active ? theme.colorScheme.primary : Colors.transparent,
        ),
      ),
      child: Row(
        children: [
          Icon(done ? Icons.check_circle_rounded : icon, color: color, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: active || done
                        ? theme.colorScheme.onSurface
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 11,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
