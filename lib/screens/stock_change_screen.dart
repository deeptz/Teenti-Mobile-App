import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/format.dart';
import '../core/i18n.dart';
import '../models/models.dart';
import '../services/app_state.dart';
import '../widgets/common.dart';

/// POST /stock/changes : one endpoint, three kinds of change.
///  - restock  : goods came in
///  - count    : set the real number on the shelf
///  - transfer : move stock to another shop
/// Pops with `true` when saved.
class StockChangeScreen extends StatefulWidget {
  const StockChangeScreen({super.key, required this.product});

  final Product product;

  @override
  State<StockChangeScreen> createState() => _StockChangeScreenState();
}

class _StockChangeScreenState extends State<StockChangeScreen> {
  final _qty = TextEditingController();
  final _unitCost = TextEditingController();
  final _note = TextEditingController();

  String _type = 'restock';
  late int _shopId;
  int? _toShopId;
  bool _updateBuying = false;
  bool _saving = false;

  List<Shop> get _shops => appState.shops;

  @override
  void initState() {
    super.initState();
    _shopId = appState.currentShop?.id ?? _shops.first.id;
  }

  @override
  void dispose() {
    _qty.dispose();
    _unitCost.dispose();
    _note.dispose();
    super.dispose();
  }

  double? _num(TextEditingController c) =>
      double.tryParse(c.text.replaceAll(',', '').trim());

  double _stockIn(int shopId) {
    for (final s in widget.product.stockByShop) {
      if (s.shopId == shopId) return s.qty;
    }
    return 0;
  }

  Future<void> _save() async {
    final qty = _num(_qty);
    if (qty == null || qty < 0 || (_type != 'count' && qty == 0)) {
      toast(context, tr('Enter a quantity.'));
      return;
    }
    if (_type == 'transfer' && _toShopId == null) {
      toast(context, tr('Choose the shop to move the stock to.'));
      return;
    }

    final body = <String, dynamic>{
      'type': _type,
      'product_id': widget.product.id,
      'shop_id': _shopId,
      'qty': qty,
      if (_note.text.trim().isNotEmpty) 'note': _note.text.trim(),
      if (_type == 'transfer') 'to_shop_id': _toShopId,
      if (_type == 'restock' && _num(_unitCost) != null)
        'unit_cost': _num(_unitCost),
      if (_type == 'restock' && _updateBuying) 'update_buying_price': true,
    };

    HapticFeedback.mediumImpact();
    setState(() => _saving = true);
    try {
      await api.stockChange(body);
      if (!mounted) return;
      appState.loadProducts(); // keep the till's stock numbers fresh
      Navigator.of(context).pop(true);
    } catch (e) {
      // For example: "Main Shop only has 4 pcs."
      if (mounted) toast(context, errorText(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    const number = TextInputType.numberWithOptions(decimal: true);
    final canTransfer = _shops.length > 1;
    final narrow = MediaQuery.sizeOf(context).width <
        MediaQuery.textScalerOf(context).scale(360);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${tr('Stock')}: ${p.name}',
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
        children: [
          // Narrow phones and large system text leave no room for the icons:
          // the words would break.
          SegmentedButton<String>(
            showSelectedIcon: !narrow,
            segments: [
              ButtonSegment(
                value: 'restock',
                label: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(tr('Restock')),
                ),
                icon: narrow ? null : const Icon(Icons.add_shopping_cart_rounded),
              ),
              ButtonSegment(
                value: 'count',
                label: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(tr('Count')),
                ),
                icon: narrow ? null : const Icon(Icons.pin_outlined),
              ),
              ButtonSegment(
                value: 'transfer',
                label: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(tr('Transfer')),
                ),
                icon: narrow ? null : const Icon(Icons.swap_horiz_rounded),
                enabled: canTransfer,
              ),
            ],
            selected: {_type},
            onSelectionChanged: (s) {
              HapticFeedback.selectionClick();
              setState(() => _type = s.first);
            },
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline_rounded,
                    size: 20, color: theme.colorScheme.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    switch (_type) {
                      'restock' => tr('Goods came in: add them to the stock.'),
                      'count' =>
                        tr('Stock take: type the real number on the shelf.'),
                      _ => tr('Move stock from one shop to another.'),
                    },
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (_shops.length > 1)
            DropdownButtonFormField<int>(
              isExpanded: true,
              style: Theme.of(context).textTheme.bodyMedium,
              value: _shopId,
              decoration: InputDecoration(
                labelText: _type == 'transfer' ? tr('From shop') : tr('Shop'),
                prefixIcon: const Icon(Icons.storefront_rounded),
              ),
              items: [
                for (final s in _shops)
                  DropdownMenuItem(
                    value: s.id,
                    child: Text(
                      '${titleCase(s.name)} (${qtyText(_stockIn(s.id))} ${p.unit})',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (v) {
                HapticFeedback.selectionClick();
                setState(() {
                  _shopId = v ?? _shopId;
                  if (_toShopId == _shopId) _toShopId = null;
                });
              },
            ),
          if (_type == 'transfer') ...[
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              isExpanded: true,
              style: Theme.of(context).textTheme.bodyMedium,
              value: _toShopId,
              decoration: InputDecoration(
                labelText: tr('To shop'),
                prefixIcon: const Icon(Icons.output_rounded),
              ),
              items: [
                for (final s in _shops.where((s) => s.id != _shopId))
                  DropdownMenuItem(
                    value: s.id,
                    child: Text(
                      titleCase(s.name),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (v) {
                HapticFeedback.selectionClick();
                setState(() => _toShopId = v);
              },
            ),
          ],
          const SizedBox(height: 12),
          TextField(
            style: Theme.of(context).textTheme.bodyMedium,
            controller: _qty,
            keyboardType: number,
            decoration: InputDecoration(
              labelText: _type == 'count'
                  ? '${tr('Quantity on shelf')} (${p.unit})'
                  : '${tr('Quantity')} (${p.unit})',
              suffixText: p.unit,
              prefixIcon: const Icon(Icons.numbers_rounded),
            ),
          ),
          if (_type == 'restock') ...[
            if (appState.can('costs.view')) ...[
              const SizedBox(height: 12),
              TextField(
                style: Theme.of(context).textTheme.bodyMedium,
                controller: _unitCost,
                keyboardType: number,
                decoration: InputDecoration(
                  labelText: trf('Cost per {unit} (optional)', {'unit': p.unit}),
                  prefixText: 'TZS ',
                  prefixIcon: const Icon(Icons.shopping_bag_outlined),
                  helperText: p.buyingPrice == null
                      ? null
                      : trf('Defaults to {price}', {'price': money(p.buyingPrice!)}),
                ),
              ),
              const SizedBox(height: 8),
              Card(
                elevation: 0,
                color: theme.colorScheme.surfaceContainerLow,
                child: SwitchListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14),
                  title: Text(tr('Make this the new buying price')),
                  value: _updateBuying,
                  onChanged: (v) {
                    HapticFeedback.selectionClick();
                    setState(() => _updateBuying = v);
                  },
                ),
              ),
            ],
          ],
          const SizedBox(height: 12),
          TextField(
            style: Theme.of(context).textTheme.bodyMedium,
            controller: _note,
            decoration: InputDecoration(
              labelText: tr('Note (optional)'),
              hintText: tr('For example Invoice 5521'),
              prefixIcon: const Icon(Icons.note_outlined),
            ),
          ),
        ],
      ),
      bottomSheet: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 12,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          child: FilledButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(tr('Save Stock Change')),
          ),
        ),
      ),
    );
  }
}
