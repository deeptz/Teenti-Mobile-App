import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/api_client.dart';
import '../core/format.dart';
import '../core/i18n.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/app_state.dart';
import '../widgets/common.dart';
import 'product_detail_screen.dart';

/// The products behind the stock warning on the dashboard, for the shop chosen
/// there. It leaves the till's shop alone: changing that empties the cart.
class StockAlertsScreen extends StatefulWidget {
  const StockAlertsScreen({super.key, this.shopId, required this.status});

  /// Null is all shops.
  final int? shopId;

  /// low_stock or out_of_stock
  final String status;

  @override
  State<StockAlertsScreen> createState() => _StockAlertsScreenState();
}

class _StockAlertsScreenState extends State<StockAlertsScreen> {
  late String _status = widget.status;
  List<Product> _items = [];
  bool _loading = true;
  String? _error;
  int _request = 0; // an earlier answer that arrives later doesn't count

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final request = ++_request;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await api.products(shopId: widget.shopId, status: _status);
      if (mounted && request == _request) setState(() => _items = list);
    } on ApiException catch (e) {
      if (mounted && request == _request) setState(() => _error = e.message);
    } finally {
      if (mounted && request == _request) setState(() => _loading = false);
    }
  }

  Future<void> _openDetail(Product p) async {
    HapticFeedback.selectionClick();
    await Navigator.of(context).push<void>(MaterialPageRoute<void>(
        builder: (_) => ProductDetailScreen(productId: p.id)));
    if (!mounted) return;
    _load();
    appState.loadProducts(); // keep the till in step
  }

  String get _shopName {
    for (final s in appState.me?.shops ?? const <Shop>[]) {
      if (s.id == widget.shopId) return titleCase(s.name);
    }
    return tr('All shops');
  }

  @override
  Widget build(BuildContext context) {
    final several = (appState.me?.shops.length ?? 0) > 1;
    return Scaffold(
      appBar: AppBar(title: Text(tr('Stock alerts'))),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (several) ...[
                  Text(_shopName,
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 4),
                ],
                ChipRow<String>(
                  options: [
                    ('low_stock', tr('Low on stock')),
                    ('out_of_stock', tr('Finished')),
                  ],
                  selected: _status,
                  onSelected: (v) {
                    _status = v;
                    _load();
                  },
                ),
              ],
            ),
          ),
          Expanded(child: _body(context)),
        ],
      ),
    );
  }

  Widget _body(BuildContext context) {
    if (_loading) return const Spinner();
    if (_error != null) return ErrorView(message: _error!, onRetry: _load);
    if (_items.isEmpty) {
      return EmptyView(
        _status == 'low_stock'
            ? tr('Nothing is low on stock.')
            : tr('Nothing is out of stock.'),
        icon: Icons.inventory_2_outlined,
      );
    }
    final theme = Theme.of(context);
    final canOpen = appState.can('products.edit') || appState.can('stock.edit');
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
        itemCount: _items.length,
        itemBuilder: (_, i) {
          final p = _items[i];
          return Card(
            elevation: 0,
            margin: const EdgeInsets.only(bottom: 8),
            color: theme.colorScheme.surfaceContainerLow,
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              title: Text(p.name),
              subtitle: Text([
                if (p.reorderLevel > 0)
                  '${tr('Reorder at')} ${qtyText(p.reorderLevel)} ${p.unit}',
                if (widget.shopId == null && p.stockByShop.length > 1)
                  for (final s in p.stockByShop)
                    '${titleCase(s.shopName)}: ${qtyText(s.qty)}',
                if (p.reorderLevel <= 0 && (p.sku ?? '').isNotEmpty) p.sku!,
              ].join(' · ')),
              trailing: Text(
                '${qtyText(p.stock)} ${p.unit}',
                style: theme.textTheme.titleSmall?.tabular.copyWith(
                  color: p.outOfStock
                      ? theme.colorScheme.error
                      : theme.colorScheme.primary,
                ),
              ),
              onTap: canOpen ? () => _openDetail(p) : null,
            ),
          );
        },
      ),
    );
  }
}
