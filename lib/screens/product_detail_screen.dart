import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/api_client.dart';
import '../core/format.dart';
import '../models/models.dart';
import '../services/app_state.dart';
import '../widgets/common.dart';
import 'product_form_screen.dart';
import 'stock_change_screen.dart';

/// GET /products/{id}: stock in every shop and, for people with `stock.edit`,
/// the latest stock moves.
class ProductDetailScreen extends StatefulWidget {
  const ProductDetailScreen({super.key, required this.productId});

  final int productId;

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  Product? _p;
  bool _loading = true;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final p = await api.product(widget.productId);
      if (mounted) setState(() => _p = p);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _edit() async {
    HapticFeedback.selectionClick();
    final saved = await Navigator.of(context).push<bool>(MaterialPageRoute<bool>(
        builder: (_) => ProductFormScreen(product: _p)));
    if (saved == true && mounted) _load();
  }

  Future<void> _changeStock() async {
    HapticFeedback.selectionClick();
    final saved = await Navigator.of(context).push<bool>(MaterialPageRoute<bool>(
        builder: (_) => StockChangeScreen(product: _p!)));
    if (saved == true && mounted) _load();
  }

  Future<void> _archive(bool archive) async {
    HapticFeedback.mediumImpact();
    final confirm = await showAppBottomSheet<bool>(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              archive ? 'Archive ${_p?.name}?' : 'Restore ${_p?.name}?',
              style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            Text(
              archive
                  ? 'This product will be hidden from the till catalog.'
                  : 'This product will show on the till again.',
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: archive
                          ? Theme.of(ctx).colorScheme.error
                          : Theme.of(ctx).colorScheme.primary,
                    ),
                    onPressed: () => Navigator.pop(ctx, true),
                    child: Text(archive ? 'Archive' : 'Restore'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    if (confirm != true) return;

    setState(() => _busy = true);
    try {
      final p =
          await api.updateProduct(widget.productId, {'archived': archive});
      if (mounted) {
        setState(() => _p = p);
        toast(context, archive ? 'Product archived.' : 'Product restored.');
      }
    } catch (e) {
      if (mounted) toast(context, errorText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _moveLabel(String type) => switch (type) {
        'restock' => 'Restock',
        'sale' => 'Sale',
        'void' => 'Sale voided',
        'adjust' => 'Stock count',
        'transfer_in' => 'Transfer in',
        'transfer_out' => 'Transfer out',
        _ => type,
      };

  @override
  Widget build(BuildContext context) {
    final p = _p;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          p?.name ?? 'Product Detail',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: _loading && p == null
          ? const Spinner()
          : _error != null && p == null
              ? ErrorView(message: _error!, onRetry: _load)
              : p == null
                  ? const SizedBox.shrink()
                  : _content(context, p),
    );
  }

  Widget _content(BuildContext context, Product p) {
    final theme = Theme.of(context);
    final canEdit = appState.can('products.edit');
    final canStock = appState.can('stock.edit');
    final vat = appState.me!.business.vatRegistered;

    Widget kv(String k, String v, {bool isBold = false, Color? color}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(k, style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
              Flexible(
                child: Text(
                  v,
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
                    color: color,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
        );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Hero(
                  tag: 'product-icon-${p.id}',
                  child: CircleAvatar(
                    radius: 28,
                    backgroundColor: theme.colorScheme.primaryContainer,
                    child: Icon(
                      Icons.inventory_2_rounded,
                      color: theme.colorScheme.primary,
                      size: 28,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Selling: ${money(p.sellingPrice)}',
                        style: TextStyle(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                if (p.archived) const Pill('Archived'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          elevation: 0,
          color: theme.colorScheme.surfaceContainerLow,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                kv('SKU / Barcode', (p.sku ?? '').isEmpty ? '-' : p.sku!),
                const Divider(height: 12),
                kv('Category', p.category?.name ?? '-'),
                const Divider(height: 12),
                kv('Unit', p.unit),
                const Divider(height: 12),
                kv('Selling price', money(p.sellingPrice), isBold: true),
                if (p.buyingPrice != null) ...[
                  const Divider(height: 12),
                  kv('Buying price', money(p.buyingPrice!)),
                ],
                if (vat) ...[
                  const Divider(height: 12),
                  kv('VAT status', p.vatExempt ? 'Exempt' : 'Standard'),
                ],
                const Divider(height: 12),
                kv('Reorder level', qtyText(p.reorderLevel)),
                const Divider(height: 12),
                kv(
                  'Stock (this shop / all)',
                  '${qtyText(p.stock)} ${p.unit}',
                  isBold: true,
                  color: p.outOfStock
                      ? theme.colorScheme.error
                      : p.lowStock
                          ? Colors.orange.shade800
                          : null,
                ),
                const Divider(height: 12),
                kv('Status', switch (p.stockStatus) {
                  'out_of_stock' => 'Out of stock',
                  'low_stock' => 'Low stock',
                  _ => 'In stock',
                }),
              ],
            ),
          ),
        ),
        const SectionTitle('Stock by shop'),
        Card(
          elevation: 0,
          color: theme.colorScheme.surfaceContainerLow,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                for (var i = 0; i < p.stockByShop.length; i++) ...[
                  if (i > 0) const Divider(height: 12),
                  kv(
                    p.stockByShop[i].shopName,
                    '${qtyText(p.stockByShop[i].qty)} ${p.unit}',
                    isBold: true,
                  ),
                ],
              ],
            ),
          ),
        ),
        if (p.recentMoves != null && p.recentMoves!.isNotEmpty) ...[
          const SectionTitle('Recent stock moves'),
          Card(
            elevation: 0,
            color: theme.colorScheme.surfaceContainerLow,
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: p.recentMoves!.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (_, i) {
                final m = p.recentMoves![i];
                return ListTile(
                  dense: true,
                  title: Text(
                    '${_moveLabel(m.type)} · ${m.qty > 0 ? '+' : ''}${qtyText(m.qty)} ${p.unit}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text([
                    m.shopName,
                    if (m.createdAt != null) fmtDateTime(m.createdAt!),
                    if ((m.userName ?? '').isNotEmpty) m.userName!,
                    if ((m.note ?? '').isNotEmpty) m.note!,
                  ].join(' · ')),
                );
              },
            ),
          ),
        ],
        const SizedBox(height: 20),
        if (canStock)
          FilledButton.icon(
            onPressed: _busy ? null : _changeStock,
            icon: const Icon(Icons.inventory_2_outlined),
            label: const Text('Restock, count or transfer'),
          ),
        if (canEdit) ...[
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _busy ? null : _edit,
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Edit product'),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: _busy ? null : () => _archive(!p.archived),
            style: TextButton.styleFrom(
              foregroundColor: p.archived
                  ? theme.colorScheme.primary
                  : theme.colorScheme.error,
            ),
            child: Text(p.archived
                ? 'Restore (show on the till again)'
                : 'Archive (hide from the till)'),
          ),
        ],
      ],
    );
  }
}
