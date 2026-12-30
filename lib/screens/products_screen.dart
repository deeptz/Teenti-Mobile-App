import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/api_client.dart';
import '../core/format.dart';
import '../core/i18n.dart';
import '../core/links.dart';
import '../core/reorder_text.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/app_state.dart';
import '../widgets/common.dart';
import 'product_detail_screen.dart';
import 'product_form_screen.dart';
import 'stock_change_screen.dart';

enum _Show { all, low, out }

/// Product list with stock for the current shop, with restock one tap away and
/// add / edit for people who may.
///
/// GET /products gives the whole catalogue at once, so searching and filtering
/// happen here, without asking the server again.
class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final _search = TextEditingController();
  _Show _show = _Show.all;
  bool _archived = false;
  int? _loadedShop;

  /// Null until the products of the current shop have been loaded.
  List<Product>? _items;
  bool _loading = true;
  bool _opening = false;
  String? _error;

  /// Only the answer to the last question counts, also when an earlier one
  /// arrives later.
  int _request = 0;

  @override
  void initState() {
    super.initState();
    appState.addListener(_shopMayHaveChanged);
    _load();
  }

  @override
  void dispose() {
    appState.removeListener(_shopMayHaveChanged);
    _search.dispose();
    super.dispose();
  }

  void _shopMayHaveChanged() {
    if (appState.currentShop?.id != _loadedShop && mounted) _load();
  }

  Future<void> _load() async {
    final request = ++_request;
    final shop = appState.currentShop?.id;
    setState(() {
      if (shop != _loadedShop) _items = null; // not another shop's stock
      _loadedShop = shop; // set now so the shop listener doesn't reload again
      _loading = true;
      _error = null;
    });
    try {
      final list =
          await api.products(shopId: shop, includeArchived: _archived);
      if (mounted && request == _request) setState(() => _items = list);
    } on ApiException catch (e) {
      if (!mounted || request != _request) return;
      if (_items == null) {
        setState(() => _error = e.message);
      } else {
        toast(context, e.message); // keep the list that is there
      }
    } finally {
      if (mounted && request == _request) setState(() => _loading = false);
    }
  }

  void _reload() {
    _load();
    appState.loadProducts(); // keep the till in step
  }

  Future<void> _openDetail(Product p) async {
    HapticFeedback.selectionClick();
    await Navigator.of(context).push<void>(MaterialPageRoute<void>(
        builder: (_) => ProductDetailScreen(productId: p.id)));
    if (mounted) _reload();
  }

  /// Straight to the stock form, without the product page in between.
  Future<void> _changeStock(Product p) async {
    if (_opening) return; // a second tap would open it twice
    HapticFeedback.selectionClick();
    setState(() => _opening = true);
    try {
      // The form shows the stock of every shop: only this answer has it.
      final full = await api.product(p.id);
      if (!mounted) return;
      setState(() => _opening = false);
      final saved = await Navigator.of(context).push<bool>(
          MaterialPageRoute<bool>(
              builder: (_) => StockChangeScreen(product: full)));
      if (saved == true && mounted) _load(); // the form reloads the till
    } catch (e) {
      if (mounted) toast(context, errorText(e));
    } finally {
      if (mounted && _opening) setState(() => _opening = false);
    }
  }

  Future<void> _add() async {
    HapticFeedback.lightImpact();
    final saved = await Navigator.of(context).push<bool>(
        MaterialPageRoute<bool>(builder: (_) => const ProductFormScreen()));
    if (saved == true && mounted) _reload();
  }

  /// Opens WhatsApp with the products on the screen as a message. The person
  /// chooses there who gets it, and can still change the text.
  Future<void> _sendList(List<Product> products) async {
    HapticFeedback.lightImpact();
    final text =
        buildReorderList(products, shopName: appState.currentShop?.name);
    final opened =
        await openUrl('https://wa.me/?text=${Uri.encodeComponent(text)}');
    if (!opened && mounted) toast(context, tr('Could not open WhatsApp.'));
  }

  static bool _isOut(Product p) => !p.archived && p.outOfStock;
  static bool _isLow(Product p) => !p.archived && !p.outOfStock && p.lowStock;

  List<Product> get _shown {
    final q = _search.text.trim().toLowerCase();
    return [
      for (final p in _items ?? const <Product>[])
        if (switch (_show) {
              _Show.all => true,
              _Show.low => _isLow(p),
              _Show.out => _isOut(p),
            } &&
            (q.isEmpty ||
                p.name.toLowerCase().contains(q) ||
                (p.sku ?? '').toLowerCase().contains(q) ||
                (p.category?.name ?? '').toLowerCase().contains(q)))
          p,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final canEdit = appState.can('products.edit');
    final items = _items;
    // How many there are, on the button itself.
    String label(String text, bool Function(Product) test) => items == null
        ? tr(text)
        : '${tr(text)} (${items.where(test).length})';

    return Scaffold(
      floatingActionButton: canEdit
          ? FloatingActionButton.extended(
              onPressed: _add,
              icon: const Icon(Icons.add_rounded),
              label: Text(tr('Add product')),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: TextField(
              style: theme.textTheme.bodyMedium,
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: tr('Search name or SKU'),
                prefixIcon: const Icon(Icons.search_rounded),
                isDense: true,
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: tr('Clear'),
                        icon: const Icon(Icons.clear_rounded),
                        onPressed: () => setState(_search.clear),
                      ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(16, 4, canEdit ? 8 : 16, 0),
            child: Row(
              children: [
                Expanded(
                  child: ChipRow<_Show>(
                    options: [
                      (_Show.all, label('All', (_) => true)),
                      (_Show.low, label('Low', _isLow)),
                      (_Show.out, label('Out', _isOut)),
                    ],
                    selected: _show,
                    onSelected: (v) => setState(() => _show = v),
                  ),
                ),
                if (canEdit) _archivedFilter(theme),
              ],
            ),
          ),
          // Always the same height, so nothing jumps while loading.
          SizedBox(
            height: 2,
            child: _opening || _loading && items != null
                ? const LinearProgressIndicator()
                : null,
          ),
          Expanded(child: _body(theme)),
        ],
      ),
    );
  }

  /// Rarely needed, so behind an icon. It is colored while they are shown.
  Widget _archivedFilter(ThemeData theme) => PopupMenuButton<bool>(
        tooltip: tr('Show archived'),
        position: PopupMenuPosition.under,
        icon: Icon(
          Icons.filter_list_rounded,
          color: _archived ? theme.colorScheme.primary : null,
        ),
        onSelected: (v) {
          HapticFeedback.selectionClick();
          _archived = v;
          _load();
        },
        itemBuilder: (_) => [
          CheckedPopupMenuItem(
            value: !_archived,
            checked: _archived,
            child:
                Text(tr('Show archived'), style: theme.textTheme.bodyMedium),
          ),
        ],
      );

  Widget _body(ThemeData theme) {
    if (_error != null) return ErrorView(message: _error!, onRetry: _load);
    if (_items == null) return const Spinner();
    final shown = _shown;
    if (shown.isEmpty) {
      return EmptyView(
        _search.text.trim().isNotEmpty
            ? tr('No products found.')
            : switch (_show) {
                _Show.all => tr('No products yet.'),
                _Show.low => tr('Nothing is low on stock.'),
                _Show.out => tr('Nothing is out of stock.'),
              },
        icon: Icons.inventory_2_outlined,
      );
    }

    final canStock = appState.can('stock.edit');
    // Only the rows near the screen are built.
    return RefreshIndicator(
      onRefresh: _load,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          if (_show != _Show.all)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              sliver: SliverToBoxAdapter(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    backgroundColor: theme.colorScheme.surface,
                  ),
                  onPressed: () => _sendList(shown),
                  icon: const Icon(Icons.send_rounded, size: 20),
                  label: Text(tr('Send this list on WhatsApp')),
                ),
              ),
            ),
          SliverPadding(
            // Room below for the Add product button.
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
            sliver: SliverList.separated(
              itemCount: shown.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (_, i) => Card(
                margin: EdgeInsets.zero,
                clipBehavior: Clip.antiAlias, // the tap effect stays inside
                child: _row(theme, shown[i], canStock),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(ThemeData theme, Product p, bool canStock) {
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final color = p.archived
        ? scheme.onSurfaceVariant
        : p.outOfStock
            ? scheme.error
            : p.lowStock
                ? (dark ? Colors.orange.shade300 : Colors.orange.shade800)
                : null;

    return ListTile(
      contentPadding: EdgeInsets.only(left: 16, right: canStock ? 4 : 16),
      title: Wrap(
        spacing: 8,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(p.name),
          if (p.archived) Pill(tr('Archived')),
        ],
      ),
      subtitle: Text([
        money(p.sellingPrice),
        if (p.category != null) p.category!.name,
        if (_isLow(p) && p.reorderLevel > 0)
          '${tr('Reorder at')} ${qtyText(p.reorderLevel)}',
      ].join(' · ')),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Shrinks to fit the row with large system text.
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width * 0.28,
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                p.outOfStock ? tr('Out') : '${qtyText(p.stock)} ${p.unit}',
                style:
                    theme.textTheme.titleSmall?.tabular.copyWith(color: color),
              ),
            ),
          ),
          if (canStock)
            IconButton(
              tooltip: tr('Restock, count or transfer'),
              icon: const Icon(Icons.add_circle_outline_rounded),
              color: scheme.primary,
              onPressed: p.archived ? null : () => _changeStock(p),
            ),
        ],
      ),
      onTap: () => _openDetail(p),
    );
  }
}
