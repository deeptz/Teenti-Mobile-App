import 'package:flutter/material.dart';

import '../core/format.dart';
import '../models/models.dart';
import '../services/app_state.dart';
import '../widgets/common.dart';

/// Add a product (POST /products) or edit one (PATCH /products/{id}, sending
/// only the fields that changed). Pops with `true` when saved.
class ProductFormScreen extends StatefulWidget {
  const ProductFormScreen({super.key, this.product});

  final Product? product;

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _sku;
  late final TextEditingController _unit;
  late final TextEditingController _buying;
  late final TextEditingController _selling;
  late final TextEditingController _reorder;
  late bool _vatExempt;
  int? _categoryId;

  List<Category> _categories = [];
  final Map<int, TextEditingController> _opening = {};
  bool _saving = false;

  Product? get _p => widget.product;
  bool get _isEdit => _p != null;
  bool get _canSeeCosts => appState.can('costs.view');

  @override
  void initState() {
    super.initState();
    final p = _p;
    _name = TextEditingController(text: p?.name ?? '');
    _sku = TextEditingController(text: p?.sku ?? '');
    _unit = TextEditingController(text: p?.unit ?? 'pcs');
    _buying = TextEditingController(
        text: p?.buyingPrice == null ? '' : qtyText(p!.buyingPrice!));
    _selling =
        TextEditingController(text: p == null ? '' : qtyText(p.sellingPrice));
    _reorder = TextEditingController(text: p == null ? '' : qtyText(p.reorderLevel));
    _vatExempt = p?.vatExempt ?? false;
    _categoryId = p?.category?.id;

    if (!_isEdit) {
      for (final s in appState.shops) {
        _opening[s.id] = TextEditingController();
      }
    }
    _loadCategories();
  }

  @override
  void dispose() {
    for (final c in [_name, _sku, _unit, _buying, _selling, _reorder]) {
      c.dispose();
    }
    for (final c in _opening.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _loadCategories() async {
    try {
      final list = await api.categories();
      if (mounted) setState(() => _categories = list);
    } catch (_) {}
  }

  Future<void> _newCategory() async {
    final c = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New category'),
        content: TextField(
            controller: c,
            autofocus: true,
            decoration: const InputDecoration(labelText: 'Category name')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(88, 40)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    if (ok != true || c.text.trim().isEmpty) return;
    try {
      final cat = await api.addCategory(c.text.trim());
      if (!mounted) return;
      setState(() {
        _categories = [
          ..._categories.where((x) => x.id != cat.id),
          cat,
        ];
        _categoryId = cat.id;
      });
    } catch (e) {
      if (mounted) toast(context, errorText(e));
    }
  }

  double? _num(TextEditingController c) =>
      double.tryParse(c.text.replaceAll(',', '').trim());

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      if (_isEdit) {
        final body = _changes();
        if (body.isEmpty) {
          if (mounted) Navigator.of(context).pop(false);
          return;
        }
        await api.updateProduct(_p!.id, body);
      } else {
        await api.createProduct(_newBody());
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) toast(context, errorText(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Map<String, dynamic> _newBody() {
    final opening = <Map<String, dynamic>>[];
    _opening.forEach((shopId, c) {
      final q = _num(c);
      if (q != null && q > 0) opening.add({'shop_id': shopId, 'qty': q});
    });
    return {
      'name': _name.text.trim(),
      if (_sku.text.trim().isNotEmpty) 'sku': _sku.text.trim(),
      if (_categoryId != null) 'category_id': _categoryId,
      if (_unit.text.trim().isNotEmpty) 'unit': _unit.text.trim(),
      if (_canSeeCosts && _num(_buying) != null) 'buying_price': _num(_buying),
      if (_num(_selling) != null) 'selling_price': _num(_selling),
      'vat_exempt': _vatExempt,
      if (_num(_reorder) != null) 'reorder_level': _num(_reorder),
      if (opening.isNotEmpty) 'opening_stock': opening,
    };
  }

  /// Only the fields that changed.
  Map<String, dynamic> _changes() {
    final p = _p!;
    final body = <String, dynamic>{};
    if (_name.text.trim() != p.name) body['name'] = _name.text.trim();
    if (_sku.text.trim() != (p.sku ?? '')) body['sku'] = _sku.text.trim();
    if (_categoryId != p.category?.id && _categoryId != null) {
      body['category_id'] = _categoryId;
    }
    if (_unit.text.trim() != p.unit) body['unit'] = _unit.text.trim();
    if (_canSeeCosts) {
      final b = _num(_buying);
      if (b != null && b != p.buyingPrice) body['buying_price'] = b;
    }
    final s = _num(_selling);
    if (s != null && s != p.sellingPrice) body['selling_price'] = s;
    if (_vatExempt != p.vatExempt) body['vat_exempt'] = _vatExempt;
    final r = _num(_reorder);
    if (r != null && r != p.reorderLevel) body['reorder_level'] = r;
    return body;
  }

  String? _required(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Required' : null;

  String? _price(String? v) {
    final n = double.tryParse((v ?? '').replaceAll(',', '').trim());
    return (n == null || n < 0) ? 'Enter a price' : null;
  }

  @override
  Widget build(BuildContext context) {
    final vatRegistered = appState.me!.business.vatRegistered;
    const number = TextInputType.numberWithOptions(decimal: true);

    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit product' : 'Add product')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Name'),
              validator: _required,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _sku,
              decoration: const InputDecoration(labelText: 'SKU / barcode (optional)'),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<int?>(
                    value: _categories.any((c) => c.id == _categoryId)
                        ? _categoryId
                        : null,
                    decoration: const InputDecoration(labelText: 'Category'),
                    items: [
                      const DropdownMenuItem<int?>(
                          value: null, child: Text('None')),
                      for (final c in _categories)
                        DropdownMenuItem<int?>(value: c.id, child: Text(c.name)),
                    ],
                    onChanged: (v) => setState(() => _categoryId = v),
                  ),
                ),
                IconButton(
                  tooltip: 'New category',
                  icon: const Icon(Icons.add_circle_outline),
                  onPressed: _newCategory,
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _unit,
              decoration: const InputDecoration(
                  labelText: 'Unit', helperText: 'For example pcs, kg, litre'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _selling,
              keyboardType: number,
              decoration: const InputDecoration(
                  labelText: 'Selling price (TZS)'),
              validator: _price,
            ),
            // Buying price is only for people with costs.view.
            if (_canSeeCosts) ...[
              const SizedBox(height: 12),
              TextFormField(
                controller: _buying,
                keyboardType: number,
                decoration:
                const InputDecoration(labelText: 'Buying price (TZS)'),
              ),
            ],
            const SizedBox(height: 12),
            TextFormField(
              controller: _reorder,
              keyboardType: number,
              decoration: const InputDecoration(
                  labelText: 'Reorder level',
                  helperText: 'Shows "low stock" at or below this number'),
            ),
            if (vatRegistered)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('VAT-exempt product'),
                subtitle: const Text('No VAT is charged on this item'),
                value: _vatExempt,
                onChanged: (v) => setState(() => _vatExempt = v),
              ),
            if (!_isEdit && _opening.isNotEmpty) ...[
              const SectionTitle('Opening stock'),
              for (final s in appState.shops)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: TextField(
                    controller: _opening[s.id],
                    keyboardType: number,
                    decoration: InputDecoration(labelText: s.name),
                  ),
                ),
            ],
            const SizedBox(height: 16),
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
      ),
    );
  }
}
