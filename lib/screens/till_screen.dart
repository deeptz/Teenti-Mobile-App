import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/format.dart';
import '../core/i18n.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/app_state.dart';
import '../widgets/common.dart';
import 'charge_screen.dart';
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
  TillViewMode _viewMode = TillViewMode.cart;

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
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const ChargeScreen()));
    if (mounted) _checkPending();
  }

  void _add(Product p) {
    HapticFeedback.lightImpact();
    final err = appState.addToCart(p);
    if (err != null) {
      toast(context, err);
    } else {
      setState(() => _viewMode = TillViewMode.cart);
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
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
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

  void _removeLineWithUndo(CartLine line) {
    final oldQty = line.qty;
    final oldUnitPrice = line.unitPrice;
    appState.setQty(line, 0);
    HapticFeedback.mediumImpact();

    toast(
      context,
      'Removed ${line.product.name}',
      action: SnackBarAction(
        label: 'Undo',
        onPressed: () {
          appState.addToCart(line.product);
          appState.setQty(line, oldQty);
          if (oldUnitPrice != null) {
            appState.setPrice(line, oldUnitPrice);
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
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 190,
              mainAxisExtent: 104,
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
                              '${tr('Selected Items')} (${appState.cart.length})',
                            ),
                            icon: const Icon(Icons.shopping_cart_rounded),
                          ),
                          ButtonSegment<TillViewMode>(
                            value: TillViewMode.catalog,
                            label: Text(tr('Browse Catalog')),
                            icon: Icon(Icons.grid_view_rounded),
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

    return Container(
      margin: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerLow,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(15)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.shopping_bag_outlined,
                      size: 20,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      tr('SELECTED ITEMS CART'),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.primary,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
                TextButton.icon(
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    setState(() => _viewMode = TillViewMode.catalog);
                  },
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(tr('Add More Items')),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: const Size(40, 36),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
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
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                money(l.unitPrice ?? l.product.sellingPrice),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: theme.colorScheme.onSurfaceVariant,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures()
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.remove_circle_outline_rounded),
                          iconSize: 24,
                          onPressed: () {
                            HapticFeedback.lightImpact();
                            appState.setQty(l, l.qty - 1);
                          },
                        ),
                        InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: () => _editLine(l),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surfaceContainerHighest
                                  .withValues(alpha: 0.5),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.grey.shade300),
                            ),
                            child: Text(
                              '${qtyText(l.qty)} ${l.product.unit}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.add_circle_outline_rounded),
                          iconSize: 24,
                          onPressed: () {
                            HapticFeedback.lightImpact();
                            final err = appState.setQty(l, l.qty + 1);
                            if (err != null) toast(context, err);
                          },
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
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
              Text(
                p.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  color: out ? scheme.onSurface.withValues(alpha: 0.5) : null,
                ),
              ),
              const Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      money(p.sellingPrice),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        fontFeatures: [FontFeature.tabularFigures()],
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
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: color,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                out ? tr('Out of stock') : '${qtyText(p.stock)} ${p.unit}',
                style: TextStyle(
                  fontSize: 11,
                  color: color ?? scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bottomActionBar(BuildContext context) {
    final cart = appState.cart;
    final theme = Theme.of(context);
    final hasItems = cart.isNotEmpty;
    final totalQty = cart.fold<double>(0, (a, l) => a + l.qty);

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
            if (hasItems) ...[
              InkWell(
                onTap: _charge,
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppTheme.brand.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        color: AppTheme.brand.withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.payments_rounded,
                        color: AppTheme.brand,
                        size: 22,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          appState.language == 'sw'
                              ? 'Bofya hapa kuchagua njia ya malipo (Taslimu / Mtandao wa simu) →'
                              : 'Tap here to select payment method (Cash / Mobile Money) →',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.brand,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 14,
                        color: AppTheme.brand,
                      ),
                    ],
                  ),
                ),
              ),
            ] else ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.touch_app_outlined,
                      size: 16,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        appState.language == 'sw'
                            ? 'Chagua bidhaa juu kuanza mauzo'
                            : 'Tap any product above to start a sale',
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            Row(
              children: [
                if (hasItems) ...[
                  OutlinedButton(
                    // The theme's minimum width is infinite, which a Row
                    // cannot lay out.
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                    ),
                    onPressed: () {
                      HapticFeedback.mediumImpact();
                      appState.clearCart();
                    },
                    child: Text(tr('Clear')),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: FilledButton.icon(
                    onPressed: hasItems ? _charge : null,
                    icon: hasItems
                        ? Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              qtyText(totalQty),
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          )
                        : const Icon(Icons.touch_app_rounded),
                    label: Text(
                      hasItems
                          ? (appState.language == 'sw'
                              ? 'Lipa (Taslimu / Mtandao wa simu / Kadi) →'
                              : 'Proceed to Payment (Cash / Mobile Money) →')
                          : (appState.language == 'sw'
                              ? 'Chagua bidhaa kwanza'
                              : 'Select items to proceed'),
                    ),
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
