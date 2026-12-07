import 'dart:async';

import 'package:flutter/material.dart';

import '../core/format.dart';
import '../models/models.dart';
import '../services/app_state.dart';
import '../widgets/common.dart';
import 'charge_screen.dart';
import 'payment_wait_screen.dart';

/// The till: product grid, cart and Charge.
///
/// Totals, VAT and change are worked out by the server on the Charge screen,
/// so the cart here only shows quantities.
class TillScreen extends StatefulWidget {
  const TillScreen({super.key});

  @override
  State<TillScreen> createState() => _TillScreenState();
}

class _TillScreenState extends State<TillScreen> {
  final _search = TextEditingController();
  Payment? _pending;

  @override
  void initState() {
    super.initState();
    // Refresh the catalogue when the till opens, and look for a mobile money
    // payment that was still waiting when the app was closed.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      appState.loadProducts();
      _checkPending();
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _checkPending() async {
    try {
      final list = await api.payments(status: 'pending');
      if (!mounted) return;
      setState(() => _pending = list.isEmpty ? null : list.first);
    } catch (_) {}
  }

  Future<void> _openPending() async {
    final p = _pending;
    if (p == null) return;
    await Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => PaymentWaitScreen(payment: p)));
    if (mounted) _checkPending();
  }

  Future<void> _charge() async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const ChargeScreen()));
    if (mounted) _checkPending();
  }

  void _add(Product p) {
    final err = appState.addToCart(p);
    if (err != null) toast(context, err);
  }

  Future<void> _editLine(CartLine line) async {
    final qty = TextEditingController(text: qtyText(line.qty));
    final price = TextEditingController(
        text: qtyText(line.unitPrice ?? line.product.sellingPrice));
    final canPrice = appState.can('products.edit');

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(line.product.name),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: qty,
              keyboardType:
              const TextInputType.numberWithOptions(decimal: true),
              decoration:
              InputDecoration(labelText: 'Quantity (${line.product.unit})'),
            ),
            // Only people with products.edit can change a price.
            if (canPrice) ...[
              const SizedBox(height: 12),
              TextField(
                controller: price,
                keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Unit price (TZS)'),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(88, 40)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    final q = double.tryParse(qty.text.replaceAll(',', '.').trim());
    if (q == null) {
      toast(context, 'Enter a valid quantity.');
      return;
    }
    final err = appState.setQty(line, q);
    if (err != null) {
      toast(context, err);
      return;
    }
    if (canPrice && q > 0) {
      final p = double.tryParse(price.text.replaceAll(',', '').trim());
      appState.setPrice(
          line, (p == null || p == line.product.sellingPrice) ? null : p);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final q = _search.text.trim().toLowerCase();
        final list = q.isEmpty
            ? appState.products
            : appState.products
            .where((p) =>
        p.name.toLowerCase().contains(q) ||
            (p.sku ?? '').toLowerCase() == q ||
            (p.sku ?? '').toLowerCase().contains(q))
            .toList();

        Widget body;
        if (appState.productsLoading && appState.products.isEmpty) {
          body = const Spinner();
        } else if (appState.productsError != null && appState.products.isEmpty) {
          body = ErrorView(
              message: appState.productsError!, onRetry: appState.loadProducts);
        } else if (list.isEmpty) {
          body = const EmptyView('No products found.');
        } else {
          body = GridView.builder(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 190,
              mainAxisExtent: 96,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
            ),
            itemCount: list.length,
            itemBuilder: (_, i) => _tile(context, list[i]),
          );
        }

        return Column(
          children: [
            if (_pending != null)
              MaterialBanner(
                content: Text(
                    'A mobile money payment of ${money(_pending!.amount)} is waiting.'),
                actions: [
                  TextButton(
                      onPressed: _openPending, child: const Text('Open')),
                ],
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
              child: TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Search name or SKU',
                  prefixIcon: const Icon(Icons.search),
                  isDense: true,
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.refresh),
                    tooltip: 'Refresh products',
                    onPressed: appState.loadProducts,
                  ),
                ),
              ),
            ),
            Expanded(child: body),
            if (appState.cart.isNotEmpty) _cartBar(context),
          ],
        );
      },
    );
  }

  Widget _tile(BuildContext context, Product p) {
    final scheme = Theme.of(context).colorScheme;
    final out = p.outOfStock;
    final color = out
        ? scheme.error
        : p.lowStock
        ? Colors.orange.shade800
        : null;
    return Opacity(
      opacity: out ? 0.5 : 1,
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: out ? null : () => _add(p),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                const Spacer(),
                Text(money(p.sellingPrice)),
                Text(
                  out ? 'Out of stock' : '${qtyText(p.stock)} ${p.unit}',
                  style: TextStyle(fontSize: 12, color: color),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _cartBar(BuildContext context) {
    final cart = appState.cart;
    return Material(
      elevation: 8,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 170),
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final l in cart)
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l.product.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.remove_circle_outline),
                          onPressed: () => appState.setQty(l, l.qty - 1),
                        ),
                        InkWell(
                          onTap: () => _editLine(l),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 8),
                            child: Text('${qtyText(l.qty)} ${l.product.unit}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold)),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.add_circle_outline),
                          onPressed: () {
                            final err = appState.setQty(l, l.qty + 1);
                            if (err != null) toast(context, err);
                          },
                        ),
                      ],
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                TextButton(
                    onPressed: appState.clearCart, child: const Text('Clear')),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton(
                    onPressed: _charge,
                    child: Text(
                        'Charge · ${cart.length} ${cart.length == 1 ? 'item' : 'items'}'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
