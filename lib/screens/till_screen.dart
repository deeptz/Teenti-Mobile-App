import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/format.dart';
import '../core/i18n.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/app_state.dart';
import '../widgets/common.dart';
import 'payment_sheet.dart';
import 'payment_wait_screen.dart';

enum TillViewMode { cart, catalog }
class TillScreen extends StatefulWidget {
  const TillScreen({super.key});

  @override
  State<TillScreen> createState() => _TillScreenState();
}

class _TillScreenState extends State<TillScreen> {
  final _search = TextEditingController();
  Payment? _pending;
  TillViewMode _viewMode = TillViewMode.catalog;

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
    if (appState.cart.isEmpty) return;
    HapticFeedback.mediumImpact();
    await showPaymentSheet(context);
    if (mounted) _checkPending();
  }

  void _add(Product p) {
    HapticFeedback.lightImpact();
    final err = appState.addToCart(p);
    if (err != null) {
      toast(context, err);
    } else {
      // Stay on the products, ready for the next item.
      setState(() {
        _search.clear();
        _viewMode = TillViewMode.catalog;
      });
    }
  }

  Future<void> _editLine(CartLine line) async {
    final qty = TextEditingController(text: qtyText(line.qty));
    final price = TextEditingController(
        text: qtyText(line.unitPrice ?? line.product.sellingPrice));
    final canPrice = appState.can('products.edit');

    final ok = await showAppBottomSheet<bool>(
      context: context,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                line.product.name,
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              TextField(
                style: Theme.of(context).textTheme.bodyMedium,
                controller: qty,
                autofocus: true,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Quantity (${line.product.unit})',
                  suffixText: line.product.unit,
                ),
              ),
              // Only people with products.edit can change a price.
              if (canPrice) ...[
                const SizedBox(height: 12),
                TextField(
                  style: Theme.of(context).textTheme.bodyMedium,
                  controller: price,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Unit price (TZS)',
                    prefixText: 'TZS ',
                  ),
                ),
              ],
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: Text(tr('Cancel')),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        Navigator.pop(ctx, true);
                      },
                      child: Text(tr('Save')),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
    if (ok != true || !mounted) return;

    final q = double.tryParse(qty.text.replaceAll(',', '.').trim());
    if (q == null) {
      toast(context, 'Enter a valid quantity.');
      return;
    }
    if (q <= 0) {
      _removeLineWithUndo(line);
      return;
    }
    final err = appState.setQty(line, q);
    if (err != null) {
      toast(context, err);
      return;
    }
    if (canPrice) {
      final p = double.tryParse(price.text.replaceAll(',', '').trim());
      appState.setPrice(
          line, (p == null || p == line.product.sellingPrice) ? null : p);
    }
  }

  void _removeLineWithUndo(CartLine line) {
    final index = appState.cart.indexOf(line);
    final shop = appState.currentShop?.id;
    appState.removeLine(line);
    HapticFeedback.mediumImpact();

    toast(
      context,
      'Removed ${line.product.name}',
      action: SnackBarAction(
        label: 'Undo',
        onPressed: () {
          // Not into the cart of another shop.
          if (appState.currentShop?.id == shop) {
            appState.restoreLine(line, index);
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final hasCartItems = appState.cart.isNotEmpty;
        final q = _search.text.trim().toLowerCase();
        final list = q.isEmpty
            ? appState.products
            : appState.products
                .where((p) =>
                    p.name.toLowerCase().contains(q) ||
                    (p.sku ?? '').toLowerCase() == q ||
                    (p.sku ?? '').toLowerCase().contains(q))
                .toList();

        Widget middleContent;
        if (hasCartItems && _viewMode == TillViewMode.cart) {
          middleContent = _cartListContent(context);
        } else if (appState.productsLoading && appState.products.isEmpty) {
          middleContent = const SkeletonGrid();
        } else if (appState.productsError != null &&
            appState.products.isEmpty) {
          middleContent = ErrorView(
            message: appState.productsError!,
            onRetry: appState.loadProducts,
          );
        } else if (list.isEmpty) {
          middleContent = const EmptyView(
            'No products found.',
            icon: Icons.search_off_rounded,
          );
        } else {
          middleContent = GridView.builder(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
            gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 190,
              // The cards grow with the system text size.
              mainAxisExtent: 28 + MediaQuery.textScalerOf(context).scale(80),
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
                leading: const Icon(
                  Icons.pending_actions_rounded,
                  color: Colors.orange,
                ),
                content: Text(
                    'A mobile money payment of ${money(_pending!.amount)} is waiting.'),
                actions: [
                  TextButton(
                    onPressed: _openPending,
                    child: const Text('Open'),
                  ),
                ],
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
              child: TextField(
                style: Theme.of(context).textTheme.bodyMedium,
                controller: _search,
                onChanged: (_) {
                  if (_search.text.isNotEmpty &&
                      _viewMode == TillViewMode.cart) {
                    setState(() => _viewMode = TillViewMode.catalog);
                  } else {
                    setState(() {});
                  }
                },
                decoration: InputDecoration(
                  hintText: tr('Search name or SKU to add items'),
                  prefixIcon: const Icon(Icons.search_rounded),
                  isDense: true,
                  suffixIcon: _search.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded),
                          onPressed: () {
                            _search.clear();
                            setState(() {});
                          },
                        )
                      : IconButton(
                          icon: const Icon(Icons.refresh_rounded),
                          tooltip: 'Refresh products',
                          onPressed: () {
                            HapticFeedback.lightImpact();
                            appState.loadProducts();
                          },
                        ),
                ),
              ),
            ),
            if (hasCartItems)
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: SegmentedButton<TillViewMode>(
                        segments: [
                          ButtonSegment<TillViewMode>(
                            value: TillViewMode.cart,
                            label: Text(
                              '${tr('Cart')} (${appState.cart.length})',
                            ),
                            icon: const Icon(Icons.shopping_cart_rounded),
                          ),
                          ButtonSegment<TillViewMode>(
                            value: TillViewMode.catalog,
                            label: Text(tr('Products')),
                            icon: const Icon(Icons.grid_view_rounded),
                          ),
                        ],
                        selected: {_viewMode},
                        onSelectionChanged: (s) {
                          HapticFeedback.selectionClick();
                          setState(() => _viewMode = s.first);
                        },
                      ),
                    ),
                  ],
                ),
              ),
            Expanded(child: middleContent),
            _bottomActionBar(context),
          ],
        );
      },
    );
  }

  Widget _cartListContent(BuildContext context) {
    final cart = appState.cart;
    final theme = Theme.of(context);
    // Smaller than a normal icon button, but still easy to hit.
    final small = IconButton.styleFrom(
      padding: EdgeInsets.zero,
      minimumSize: const Size.square(38),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );

    return Container(
      margin: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: ListView.separated(
        padding: const EdgeInsets.all(8),
        itemCount: cart.length,
        separatorBuilder: (_, _) => const Divider(height: 1),
        itemBuilder: (_, i) {
          final l = cart[i];
          return Dismissible(
            key: ValueKey(l.product.id),
            direction: DismissDirection.endToStart,
            background: Container(
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.only(right: 16),
              decoration: BoxDecoration(
                color: theme.colorScheme.error,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.delete_outline_rounded,
                color: Colors.white,
              ),
            ),
            onDismissed: (_) => _removeLineWithUndo(l),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                  vertical: 6, horizontal: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l.product.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${money(l.price)} · ${l.product.unit}',
                          style: theme.textTheme.bodySmall?.tabular.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  // The line's total, below its quantity. It ends where the
                  // amounts of [_totals] end, so they read as one column.
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.remove_circle_outline_rounded),
                            iconSize: 20,
                            style: small,
                            onPressed: () {
                              if (l.qty <= 1) {
                                _removeLineWithUndo(l);
                                return;
                              }
                              HapticFeedback.lightImpact();
                              appState.setQty(l, l.qty - 1);
                            },
                          ),
                          InkWell(
                            borderRadius: BorderRadius.circular(8),
                            onTap: () => _editLine(l),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.surfaceContainerHighest
                                    .withValues(alpha: 0.5),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.grey.shade300),
                              ),
                              child: Text(
                                qtyText(l.qty),
                                style: theme.textTheme.labelMedium?.tabular,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.add_circle_outline_rounded),
                            iconSize: 20,
                            style: small,
                            onPressed: () {
                              HapticFeedback.lightImpact();
                              final err = appState.setQty(l, l.qty + 1);
                              if (err != null) toast(context, err);
                            },
                          ),
                        ],
                      ),
                      Text(
                        money(l.total),
                        style: theme.textTheme.titleSmall?.tabular,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _tile(BuildContext context, Product p) {
    final scheme = Theme.of(context).colorScheme;
    final out = p.outOfStock;
    final inCart = appState.cart
        .where((l) => l.product.id == p.id)
        .fold(0.0, (sum, l) => sum + l.qty);
    final color = out
        ? scheme.error
        : p.lowStock
            ? Colors.orange.shade800
            : null;

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: out ? null : () => _add(p),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      p.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: out
                            ? scheme.onSurface.withValues(alpha: 0.5)
                            : null,
                      ),
                    ),
                  ),
                  if (inCart > 0) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: scheme.primary,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '× ${qtyText(inCart)}',
                        style: Theme.of(context)
                            .textTheme
                            .labelMedium
                            ?.tabular
                            .copyWith(color: scheme.onPrimary),
                      ),
                    ),
                  ],
                ],
              ),
              const Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        money(p.sellingPrice),
                        style: Theme.of(context).textTheme.titleSmall?.tabular,
                      ),
                    ),
                  ),
                  if (out || p.lowStock)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: (color ?? scheme.primary)
                            .withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        out ? tr('Out') : tr('Low'),
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: color,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                out ? tr('Out of stock') : '${qtyText(p.stock)} ${p.unit}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: color ?? scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// What the cart comes to. A business without VAT only has a total.
  Widget _totals(ThemeData theme) {
    final business = appState.me?.business;
    // Rounded first, so that the lines add up to the total.
    final total = appState.cartTotal.round();
    final vat = appState.cartVat.round();

    Widget row(String label, int amount, TextStyle? style) => Padding(
          // With the 12 of the bar, the same edges as the rows of the cart:
          // 12 margin, 1 border, 8 list and 4 row.
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 2),
          child: Row(
            children: [
              Expanded(child: Text(label, style: style)),
              const SizedBox(width: 8),
              // Shrinks with large system text, so the label keeps its room.
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.sizeOf(context).width * 0.45,
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(money(amount), style: style?.tabular),
                ),
              ),
            ],
          ),
        );

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        children: [
          if (business != null && business.vatRegistered) ...[
            row(tr('Subtotal before VAT'), total - vat,
                theme.textTheme.bodyMedium),
            row('VAT (${qtyText(business.vatRate)}%)', vat,
                theme.textTheme.bodyMedium),
          ],
          row(tr('Total'), total, theme.textTheme.titleMedium),
        ],
      ),
    );
  }

  Widget _bottomActionBar(BuildContext context) {
    final theme = Theme.of(context);
    final hasItems = appState.cart.isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(top: BorderSide(color: Colors.grey.shade200)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (hasItems && _viewMode == TillViewMode.cart) _totals(theme),
            FilledButton(
              // The main button of the sale is larger than the others.
              style: FilledButton.styleFrom(
                textStyle: theme.textTheme.titleMedium?.tabular,
              ),
              onPressed: hasItems ? _charge : null,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  hasItems
                      ? '${tr('Complete sale')} · ${money(appState.cartTotal)}'
                      : (appState.language == 'sw'
                          ? 'Chagua bidhaa kwanza'
                          : 'Select items to proceed'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
