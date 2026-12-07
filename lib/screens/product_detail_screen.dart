import 'package:flutter/material.dart';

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
    final saved = await Navigator.of(context).push<bool>(MaterialPageRoute<bool>(
        builder: (_) => ProductFormScreen(product: _p)));
    if (saved == true && mounted) _load();
  }

  Future<void> _changeStock() async {
    final saved = await Navigator.of(context).push<bool>(MaterialPageRoute<bool>(
        builder: (_) => StockChangeScreen(product: _p!)));
    if (saved == true && mounted) _load();
  }

  Future<void> _archive(bool archive) async {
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
      appBar: AppBar(title: Text(p?.name ?? 'Product')),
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

    Widget kv(String k, String v) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [Text(k), Flexible(child: Text(v, textAlign: TextAlign.end))],
      ),
    );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (p.archived)
          const Align(alignment: Alignment.centerLeft, child: Pill('Archived')),
        kv('SKU', (p.sku ?? '').isEmpty ? '-' : p.sku!),
        kv('Category', p.category?.name ?? '-'),
        kv('Unit', p.unit),
        kv('Selling price', money(p.sellingPrice)),
        if (p.buyingPrice != null) kv('Buying price', money(p.buyingPrice!)),
        if (vat) kv('VAT', p.vatExempt ? 'Exempt' : 'Standard'),
        kv('Reorder level', qtyText(p.reorderLevel)),
        kv('Stock (this shop / all)', '${qtyText(p.stock)} ${p.unit}'),
        kv('Status', switch (p.stockStatus) {
          'out_of_stock' => 'Out of stock',
          'low_stock' => 'Low stock',
          _ => 'In stock',
        }),
        const SectionTitle('Stock by shop'),
        for (final s in p.stockByShop)
          kv(s.shopName, '${qtyText(s.qty)} ${p.unit}'),
        if (p.recentMoves != null && p.recentMoves!.isNotEmpty) ...[
          const SectionTitle('Recent stock moves'),
          for (final m in p.recentMoves!)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(
                  '${_moveLabel(m.type)} · ${m.qty > 0 ? '+' : ''}${qtyText(m.qty)} ${p.unit}'),
              subtitle: Text([
                m.shopName,
                if (m.createdAt != null) fmtDateTime(m.createdAt!),
                if ((m.userName ?? '').isNotEmpty) m.userName!,
                if ((m.note ?? '').isNotEmpty) m.note!,
              ].join(' · ')),
            ),
        ],
        const SizedBox(height: 16),
        if (canStock)
          FilledButton.icon(
            onPressed: _busy ? null : _changeStock,
            icon: const Icon(Icons.inventory_2_outlined),
            label: const Text('Restock, count or transfer'),
          ),
        if (canEdit) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _busy ? null : _edit,
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Edit product'),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: _busy ? null : () => _archive(!p.archived),
            style: TextButton.styleFrom(
                foregroundColor:
                p.archived ? theme.colorScheme.primary : theme.colorScheme.error),
            child: Text(p.archived
                ? 'Restore (show on the till again)'
                : 'Archive (hide from the till)'),
          ),
        ],
      ],
    );
  }
}
