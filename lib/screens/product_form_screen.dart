import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/format.dart';
import '../core/i18n.dart';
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

  /// What is already on the shelf of [_openingShop]. Only for a new product.
  final _opening = TextEditingController();
  int? _openingShop;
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

    _openingShop = appState.currentShop?.id;
    _loadCategories();
  }

  @override
  void dispose() {
    for (final c in [_name, _sku, _unit, _buying, _selling, _reorder]) {
      c.dispose();
    }
    _opening.dispose();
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
    final ok = await showAppBottomSheet<bool>(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr('New Category'),
              style: Theme.of(ctx).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            TextField(
              style: Theme.of(context).textTheme.bodyMedium,
              controller: c,
              autofocus: true,
              decoration: InputDecoration(
                labelText: tr('Category name'),
                prefixIcon: const Icon(Icons.category_outlined),
              ),
            ),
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
                    child: Text(tr('Add')),
                  ),
                ),
              ],
            ),
          ],
        ),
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
    HapticFeedback.mediumImpact();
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
    final opening = _num(_opening);
    return {
      'name': _name.text.trim(),
      if (_sku.text.trim().isNotEmpty) 'sku': _sku.text.trim(),
      if (_categoryId != null) 'category_id': _categoryId,
      if (_unit.text.trim().isNotEmpty) 'unit': _unit.text.trim(),
      if (_canSeeCosts && _num(_buying) != null) 'buying_price': _num(_buying),
      if (_num(_selling) != null) 'selling_price': _num(_selling),
      'vat_exempt': _vatExempt,
      if (_num(_reorder) != null) 'reorder_level': _num(_reorder),
      if (opening != null && opening > 0 && _openingShop != null)
        'opening_stock': [
          {'shop_id': _openingShop, 'qty': opening},
        ],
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
      (v == null || v.trim().isEmpty) ? tr('Required') : null;

  String? _optionalNumber(String? v) {
    final text = (v ?? '').replaceAll(',', '').trim();
    if (text.isEmpty) return null;
    final n = double.tryParse(text);
    return (n == null || n < 0) ? tr('Enter a quantity.') : null;
  }

  String? _price(String? v) {
    final n = double.tryParse((v ?? '').replaceAll(',', '').trim());
    return (n == null || n < 0) ? tr('Enter a price') : null;
  }

  @override
  Widget build(BuildContext context) {
    final vatRegistered = appState.me!.business.vatRegistered;
    const number = TextInputType.numberWithOptions(decimal: true);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEdit ? tr('Edit Product') : tr('Add Product'),
        ),
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
          children: [
            TextFormField(
              style: Theme.of(context).textTheme.bodyMedium,
              controller: _name,
              decoration: InputDecoration(
                labelText: tr('Name'),
                prefixIcon: const Icon(Icons.inventory_2_outlined),
              ),
              validator: _required,
            ),
            const SizedBox(height: 12),
            TextFormField(
              style: Theme.of(context).textTheme.bodyMedium,
              controller: _sku,
              decoration: InputDecoration(
                labelText: tr('SKU / Barcode (optional)'),
                prefixIcon: const Icon(Icons.qr_code_scanner_rounded),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<int?>(
                    isExpanded: true,
                    style: Theme.of(context).textTheme.bodyMedium,
                    value: _categories.any((c) => c.id == _categoryId)
                        ? _categoryId
                        : null,
                    decoration: InputDecoration(
                      labelText: tr('Category'),
                      prefixIcon: const Icon(Icons.category_outlined),
                    ),
                    items: [
                      DropdownMenuItem<int?>(
                          value: null, child: Text(tr('None'))),
                      for (final c in _categories)
                        DropdownMenuItem<int?>(
                          value: c.id,
                          child: Text(
                            c.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (v) {
                      HapticFeedback.selectionClick();
                      setState(() => _categoryId = v);
                    },
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  tooltip: tr('New category'),
                  icon: const Icon(Icons.add_rounded),
                  onPressed: _newCategory,
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              style: Theme.of(context).textTheme.bodyMedium,
              controller: _unit,
              decoration: InputDecoration(
                labelText: tr('Unit'),
                helperText: tr('For example pcs, kg, litre'),
                prefixIcon: const Icon(Icons.square_foot_rounded),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              style: Theme.of(context).textTheme.bodyMedium,
              controller: _selling,
              keyboardType: number,
              decoration: InputDecoration(
                labelText: tr('Selling price (TZS)'),
                prefixText: 'TZS ',
                prefixIcon: const Icon(Icons.sell_outlined),
                helperText: !vatRegistered || _vatExempt
                    ? null
                    : appState.me!.business.pricesIncludeVat
                        ? tr('What the customer pays, VAT included')
                        : tr('VAT is added to this price'),
              ),
              validator: _price,
            ),
            // Buying price is only for people with costs.view.
            if (_canSeeCosts) ...[
              const SizedBox(height: 12),
              TextFormField(
                style: Theme.of(context).textTheme.bodyMedium,
                controller: _buying,
                keyboardType: number,
                decoration: InputDecoration(
                  labelText: tr('Buying price (TZS)'),
                  prefixText: 'TZS ',
                  prefixIcon: const Icon(Icons.shopping_bag_outlined),
                ),
              ),
            ],
            const SizedBox(height: 12),
            TextFormField(
              style: Theme.of(context).textTheme.bodyMedium,
              controller: _reorder,
              keyboardType: number,
              decoration: InputDecoration(
                labelText: tr('Reorder level'),
                helperText: tr('Shows "low stock" at or below this number'),
                prefixIcon: const Icon(Icons.warning_amber_rounded),
              ),
            ),
            if (vatRegistered)
              Card(
                margin: const EdgeInsets.only(top: 12),
                elevation: 0,
                color: theme.colorScheme.surfaceContainerLow,
                child: SwitchListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                  title: Text(tr('VAT-exempt product')),
                  subtitle: Text(tr('No VAT is charged on this item')),
                  value: _vatExempt,
                  onChanged: (v) {
                    HapticFeedback.selectionClick();
                    setState(() => _vatExempt = v);
                  },
                ),
              ),
            if (!_isEdit && _openingShop != null) ...[
              SectionTitle(tr('Opening stock')),
              // Follows the unit typed above.
              ValueListenableBuilder(
                valueListenable: _unit,
                builder: (_, unit, _) => TextFormField(
                  style: theme.textTheme.bodyMedium,
                  controller: _opening,
                  keyboardType: number,
                  decoration: InputDecoration(
                    labelText: tr('How many do you have now?'),
                    helperText: tr('Leave it empty if there are none'),
                    suffixText: unit.text.trim(),
                    prefixIcon: const Icon(Icons.numbers_rounded),
                  ),
                  validator: _optionalNumber,
                ),
              ),
              if (appState.canPickShop) ...[
                const SizedBox(height: 12),
                // Unlike a DropdownButton, its list opens below the field.
                DropdownMenu<int>(
                  expandedInsets: EdgeInsets.zero,
                  menuHeight: 240,
                  requestFocusOnTap: false, // a list, not a search box
                  textStyle: theme.textTheme.bodyMedium,
                  label: Text(tr('Shop')),
                  leadingIcon: const Icon(Icons.storefront_rounded),
                  initialSelection: _openingShop,
                  onSelected: (v) {
                    HapticFeedback.selectionClick();
                    _openingShop = v ?? _openingShop;
                  },
                  dropdownMenuEntries: [
                    for (final s in appState.shops)
                      DropdownMenuEntry(value: s.id, label: titleCase(s.name)),
                  ],
                ),
              ],
            ],
          ],
        ),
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
                : Text(tr('Save Product')),
          ),
        ),
      ),
    );
  }
}
