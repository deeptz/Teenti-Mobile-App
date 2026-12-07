import 'package:flutter/material.dart';

import '../core/format.dart';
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
      toast(context, 'Enter a quantity.');
      return;
    }
    if (_type == 'transfer' && _toShopId == null) {
      toast(context, 'Choose the shop to move the stock to.');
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

    return Scaffold(
      appBar: AppBar(title: Text(p.name)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SegmentedButton<String>(
            segments: [
              const ButtonSegment(value: 'restock', label: Text('Restock')),
              const ButtonSegment(value: 'count', label: Text('Count')),
              ButtonSegment(
                  value: 'transfer',
                  label: const Text('Transfer'),
                  enabled: canTransfer),
            ],
            selected: {_type},
            onSelectionChanged: (s) => setState(() => _type = s.first),
          ),
          const SizedBox(height: 8),
          Text(switch (_type) {
            'restock' => 'Goods came in: add them to the stock.',
            'count' => 'Stock take: type the real number on the shelf.',
            _ => 'Move stock from one shop to another.',
          }),
          const SizedBox(height: 16),
          if (_shops.length > 1)
            DropdownButtonFormField<int>(
              value: _shopId,
              decoration: InputDecoration(
                  labelText: _type == 'transfer' ? 'From shop' : 'Shop'),
              items: [
                for (final s in _shops)
                  DropdownMenuItem(
                      value: s.id,
                      child: Text(
                          '${s.name} (${qtyText(_stockIn(s.id))} ${p.unit})')),
              ],
              onChanged: (v) => setState(() {
                _shopId = v ?? _shopId;
                if (_toShopId == _shopId) _toShopId = null;
              }),
            ),
          if (_type == 'transfer') ...[
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              value: _toShopId,
              decoration: const InputDecoration(labelText: 'To shop'),
              items: [
                for (final s in _shops.where((s) => s.id != _shopId))
                  DropdownMenuItem(value: s.id, child: Text(s.name)),
              ],
              onChanged: (v) => setState(() => _toShopId = v),
            ),
          ],
          const SizedBox(height: 12),
          TextField(
            controller: _qty,
            keyboardType: number,
            decoration: InputDecoration(
              labelText: _type == 'count'
                  ? 'Quantity on the shelf (${p.unit})'
                  : 'Quantity (${p.unit})',
            ),
          ),
          if (_type == 'restock') ...[
            // Buying prices are only for people with costs.view.
            if (appState.can('costs.view')) ...[
              const SizedBox(height: 12),
              TextField(
                controller: _unitCost,
                keyboardType: number,
                decoration: InputDecoration(
                  labelText: 'Cost per ${p.unit} (optional)',
                  helperText: p.buyingPrice == null
                      ? null
                      : 'Defaults to ${money(p.buyingPrice!)}',
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Make this the new buying price'),
                value: _updateBuying,
                onChanged: (v) => setState(() => _updateBuying = v),
              ),
            ],
          ],
          const SizedBox(height: 12),
          TextField(
            controller: _note,
            decoration: const InputDecoration(
                labelText: 'Note (optional)', hintText: 'For example Invoice 5521'),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Save'),
          ),
        ],
      ),
    );
  }
}


