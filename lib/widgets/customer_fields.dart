import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/format.dart';
import '../core/i18n.dart';
import '../services/app_state.dart';
import 'common.dart';

/// Name, phone and TIN of the customer. While someone types, it suggests
/// customers who bought before (GET /customers); choosing one fills in the
/// rest. Without `customers.view` they are plain fields.
///
/// A sale never waits for this: when the search fails, nothing is suggested.
class CustomerFields extends StatefulWidget {
  const CustomerFields({
    super.key,
    required this.phone,
    required this.name,
    required this.tin,
    required this.enabled,
  });

  final TextEditingController phone;
  final TextEditingController name;
  final TextEditingController tin;
  final bool enabled;

  @override
  State<CustomerFields> createState() => _CustomerFieldsState();
}

class _CustomerFieldsState extends State<CustomerFields> {
  Timer? _debounce;
  int _request = 0; // an earlier answer that arrives later doesn't count
  List<Map<String, dynamic>> _found = [];
  bool _byPhone = true; // which field the suggestions belong to
  Map<String, dynamic>? _chosen;

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  static String _text(Map<String, dynamic> c, String key) =>
      '${c[key] ?? ''}'.trim();

  /// "0755 123 456" and "255755123456" -> "755123456": the part that is the
  /// same however the number was written.
  static String _national(String phone) =>
      digitsOnly(phone).replaceFirst(RegExp(r'^(255|0)'), '');

  void _changed({required bool byPhone}) {
    final chosen = _chosen;
    if (chosen != null) {
      // A corrected name is still the same customer; another number is not.
      if (!byPhone) return;
      if (_national(widget.phone.text) == _national(_text(chosen, 'phone'))) {
        return;
      }
      if (widget.name.text == _text(chosen, 'name')) widget.name.clear();
      if (widget.tin.text == _text(chosen, 'tin')) widget.tin.clear();
    }
    _debounce?.cancel();
    _request++;
    setState(() {
      _chosen = null;
      _found = [];
      _byPhone = byPhone;
    });
    if (!appState.can('customers.view')) return;
    final q =
        byPhone ? _national(widget.phone.text) : widget.name.text.trim();
    if (q.length < 3) return;
    _debounce = Timer(const Duration(milliseconds: 300), () => _find(q));
  }

  Future<void> _find(String q) async {
    final request = ++_request;
    try {
      final r = await api.customers(q: q, limit: 4);
      if (!mounted || request != _request) return;
      final rows = jrows(r['data']);
      // The whole number was typed: no need to choose.
      if (_byPhone && q.length == 9 && widget.name.text.trim().isEmpty) {
        final same =
            rows.where((c) => _national(_text(c, 'phone')) == q).toList();
        if (same.length == 1) return _choose(same.single);
      }
      setState(() => _found = rows);
    } catch (_) {
      // Only a help: the fields work without it.
    }
  }

  void _choose(Map<String, dynamic> c) {
    _debounce?.cancel();
    _request++;
    setState(() {
      _chosen = c;
      _found = [];
      // Leaves the number as typed when it is the same one.
      if (_national(widget.phone.text) != _national(_text(c, 'phone'))) {
        widget.phone.text = _text(c, 'phone');
      }
      widget.name.text = _text(c, 'name');
      if (_text(c, 'tin').isNotEmpty) widget.tin.text = _text(c, 'tin');
    });
  }

  /// "12 purchases · last 28/12/2026"
  String _history(Map<String, dynamic> c) {
    final n = jnum(c['purchases']).round();
    final last = DateTime.tryParse(_text(c, 'last_purchase_at'));
    return [
      if (n > 0) n == 1 ? tr('1 purchase') : trf('{n} purchases', {'n': n}),
      if (last != null) trf('last {date}', {'date': fmtDate(last)}),
    ].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final chosen = _chosen;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          style: text.bodyMedium,
          controller: widget.name,
          enabled: widget.enabled,
          textCapitalization: TextCapitalization.words,
          onChanged: (_) => _changed(byPhone: false),
          decoration: InputDecoration(
            labelText: tr('Customer name'),
            prefixIcon: const Icon(Icons.person_outline_rounded),
          ),
        ),
        if (!_byPhone) _suggestions(),
        const SizedBox(height: 12),
        TextField(
          style: text.bodyMedium,
          controller: widget.phone,
          enabled: widget.enabled,
          keyboardType: TextInputType.phone,
          onChanged: (_) => _changed(byPhone: true),
          decoration: InputDecoration(
            labelText: tr('Customer phone'),
            helperText: chosen == null
                ? tr('With a phone number the customer is saved.')
                : [tr('Returning customer'), _history(chosen)]
                    .where((s) => s.isNotEmpty)
                    .join(' · '),
            helperMaxLines: 3,
            prefixIcon: const Icon(Icons.phone_outlined),
            suffixIcon: chosen == null
                ? null
                : Icon(Icons.check_circle_rounded,
                    color: Theme.of(context).colorScheme.primary),
          ),
        ),
        if (_byPhone) _suggestions(),
        const SizedBox(height: 12),
        TextField(
          style: text.bodyMedium,
          controller: widget.tin,
          enabled: widget.enabled,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: tr('Customer TIN (9 digits)'),
            prefixIcon: const Icon(Icons.badge_outlined),
          ),
        ),
      ],
    );
  }

  Widget _suggestions() {
    if (_found.isEmpty) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Material(
        color: scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: scheme.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: RowDivider.between([
            for (final c in _found.take(4))
              ListTile(
                enabled: widget.enabled,
                title: Text(_text(c, 'name').isEmpty
                    ? _text(c, 'phone')
                    : _text(c, 'name')),
                subtitle: Text([
                  if (_text(c, 'name').isNotEmpty) _text(c, 'phone'),
                  _history(c),
                ].where((s) => s.isNotEmpty).join(' · ')),
                onTap: () {
                  HapticFeedback.selectionClick();
                  _choose(c);
                },
              ),
          ]),
        ),
      ),
    );
  }
}
