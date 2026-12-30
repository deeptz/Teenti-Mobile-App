import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/api_client.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/app_state.dart';
import '../widgets/common.dart';
import 'product_detail_screen.dart';
import 'product_form_screen.dart';

/// Product list with stock for the current shop (GET /products), the
/// "Needs restocking" list (GET /stock/low) and add / edit for people who may.
class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final _search = TextEditingController();
  // '' = all, in_stock, low_stock, out_of_stock, or 'restock' (GET /stock/low)
  String _status = '';
  bool _archived = false;
  int? _loadedShop;
  Timer? _debounce;

  List<Product> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    appState.addListener(_shopMayHaveChanged);
    _load();
  }

  @override
  void dispose() {
    appState.removeListener(_shopMayHaveChanged);
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _shopMayHaveChanged() {
    if (appState.currentShop?.id != _loadedShop && mounted) _load();
  }

  Future<void> _load() async {
    final shop = appState.currentShop;
    _loadedShop = shop?.id; // set now so the shop listener doesn't reload again
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final List<Product> list;
      if (_status == 'restock') {
        list = await api.lowStock(shopId: shop?.id);
      } else {
        list = await api.products(
          shopId: shop?.id,
          q: _search.text.trim(),
          status: _status,
          includeArchived: _archived,
        );
      }
      if (!mounted) return;
      setState(() => _items = list);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _searchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), _load);
  }

  Future<void> _openDetail(Product p) async {
    HapticFeedback.selectionClick();
    await Navigator.of(context).push<void>(MaterialPageRoute<void>(
        builder: (_) => ProductDetailScreen(productId: p.id)));
    if (mounted) {
      _load();
      appState.loadProducts(); // keep the till in step
    }
  }

  Future<void> _add() async {
    HapticFeedback.lightImpact();
    final saved = await Navigator.of(context).push<bool>(
        MaterialPageRoute<bool>(builder: (_) => const ProductFormScreen()));
    if (saved == true && mounted) {
      _load();
      appState.loadProducts();
    }
  }

  @override
  Widget build(BuildContext context) {
    final canEdit = appState.can('products.edit');
    return Scaffold(
      floatingActionButton: canEdit
          ? FloatingActionButton.extended(
              onPressed: _add,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add product'),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: Column(
              children: [
                TextField(
                  style: Theme.of(context).textTheme.bodyMedium,
                  controller: _search,
                  onChanged: _searchChanged,
                  enabled: _status != 'restock',
                  decoration: InputDecoration(
                    hintText: 'Search name or SKU',
                    prefixIcon: const Icon(Icons.search_rounded),
                    isDense: true,
                    suffixIcon: _search.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded),
                            onPressed: () {
                              _search.clear();
                              _load();
                            },
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: 8),
                ChipRow<String>(
                  options: const [
                    ('', 'All'),
                    ('in_stock', 'In stock'),
                    ('low_stock', 'Low'),
                    ('out_of_stock', 'Out'),
                    ('restock', 'Needs restocking'),
                  ],
                  selected: _status,
                  onSelected: (v) {
                    _status = v;
                    _load();
                  },
                ),
                if (canEdit && _status != 'restock')
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Switch(
                          value: _archived,
                          onChanged: (v) {
                            HapticFeedback.selectionClick();
                            _archived = v;
                            _load();
                          },
                        ),
                        const Text('Show archived'),
                      ],
                    ),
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
      return const EmptyView(
        'No products found.',
        icon: Icons.inventory_2_outlined,
      );
    }

    final scheme = Theme.of(context).colorScheme;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.only(bottom: 88, top: 4),
        itemCount: _items.length,
        itemBuilder: (_, i) {
          final p = _items[i];
          final color = p.outOfStock
              ? scheme.error
              : p.lowStock
                  ? Colors.orange.shade800
                  : null;
          final details = [
            if ((p.sku ?? '').isNotEmpty) p.sku!,
            if (p.category != null) p.category!.name,
            'Sell ${money(p.sellingPrice)}',
            if (appState.can('costs.view') && p.buyingPrice != null)
              'Buy ${money(p.buyingPrice!)}',
          ].join(' · ');

          return Card(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: ListTile(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              leading: Hero(
                tag: 'product-icon-${p.id}',
                child: CircleAvatar(
                  backgroundColor:
                      (color ?? scheme.primary).withValues(alpha: 0.12),
                  child: Icon(
                    Icons.inventory_2_rounded,
                    color: color ?? scheme.primary,
                    size: 22,
                  ),
                ),
              ),
              title: Row(
                children: [
                  Flexible(
                    child: Text(
                      p.name,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (p.archived) ...[
                    const SizedBox(width: 8),
                    const Pill('Archived'),
                  ],
                ],
              ),
              subtitle: Text(
                details,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              // Shrinks to fit the row with large system text.
              trailing: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.sizeOf(context).width * 0.4,
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        p.outOfStock ? 'Out' : '${qtyText(p.stock)} ${p.unit}',
                        style: Theme.of(context).textTheme.titleSmall?.tabular.copyWith(
                          color: color,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                        color: Colors.grey,
                      ),
                    ],
                  ),
                ),
              ),
              onTap: () => _openDetail(p),
            ),
          );
        },
      ),
    );
  }
}
