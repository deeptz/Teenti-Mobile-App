import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/format.dart';
import '../models/models.dart';
import '../services/app_state.dart';
import '../widgets/common.dart';
import 'receipt_screen.dart';

/// GET /sales : newest first. People without `sales.view_all` only get their
/// own sales (the server does that).
class SalesScreen extends StatefulWidget {
  const SalesScreen({super.key});

  @override
  State<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends State<SalesScreen> {
  final _search = TextEditingController();
  int _days = 1; // 1 = today, 7, 30, 0 = all time
  String _status = '';
  int? _shopId;

  List<SaleSummary> _items = [];
  String? _next;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  String? get _from {
    if (_days == 0) return null;
    final t = tzNow();
    final today = DateTime.utc(t.year, t.month, t.day);
    return apiDate(today.subtract(Duration(days: _days - 1)));
  }

  String? get _to => _days == 0 ? null : apiDate(tzNow());

  Future<void> _load({bool more = false}) async {
    setState(() {
      if (more) {
        _loadingMore = true;
      } else {
        _loading = true;
        _error = null;
      }
    });
    try {
      final page = await api.sales(
        from: _from,
        to: _to,
        shopId: _shopId,
        q: _search.text.trim(),
        status: _status,
        before: more ? _next : null,
      );
      if (!mounted) return;
      setState(() {
        if (more) {
          _items = [..._items, ...page.items];
        } else {
          _items = page.items;
        }
        _next = page.nextBefore;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
          _loadingMore = false;
        });
      }
    }
  }

  Future<void> _open(SaleSummary s) async {
    try {
      final sale = await api.sale(s.id);
      if (!mounted) return;
      final changed = await Navigator.of(context).push<bool>(
          MaterialPageRoute<bool>(builder: (_) => ReceiptScreen(sale: sale)));
      if (changed == true && mounted) _load();
    } catch (e) {
      if (mounted) toast(context, errorText(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = appState.me!;
    final shops = me.shops;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
          child: Column(
            children: [
              TextField(
                controller: _search,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _load(),
                decoration: InputDecoration(
                  hintText: 'Receipt no, customer, phone or TIN',
                  prefixIcon: const Icon(Icons.search),
                  isDense: true,
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.arrow_forward),
                    onPressed: () => _load(),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              ChipRow<int>(
                options: const [
                  (1, 'Today'),
                  (7, '7 days'),
                  (30, '30 days'),
                  (0, 'All'),
                ],
                selected: _days,
                onSelected: (v) {
                  _days = v;
                  _load();
                },
              ),
              const SizedBox(height: 4),
              ChipRow<String>(
                options: const [
                  ('', 'Any status'),
                  ('completed', 'Completed'),
                  ('voided', 'Voided'),
                ],
                selected: _status,
                onSelected: (v) {
                  _status = v;
                  _load();
                },
              ),
              if (shops.length > 1 && me.user.shopId == null)
                Align(
                  alignment: Alignment.centerLeft,
                  child: DropdownButton<int?>(
                    value: _shopId,
                    hint: const Text('All shops'),
                    items: [
                      const DropdownMenuItem<int?>(
                          value: null, child: Text('All shops')),
                      for (final s in shops)
                        DropdownMenuItem<int?>(value: s.id, child: Text(s.name)),
                    ],
                    onChanged: (v) {
                      _shopId = v;
                      _load();
                    },
                  ),
                ),
            ],
          ),
        ),
        Expanded(child: _body(context)),
      ],
    );
  }

  Widget _body(BuildContext context) {
    if (_loading) return const Spinner();
    if (_error != null) return ErrorView(message: _error!, onRetry: _load);
    if (_items.isEmpty) return const EmptyView('No sales found.');

    final me = appState.me!;
    return RefreshIndicator(
      onRefresh: () => _load(),
      child: ListView.separated(
        itemCount: _items.length + (_next != null ? 1 : 0),
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (_, i) {
          if (i == _items.length) {
            return Padding(
              padding: const EdgeInsets.all(12),
              child: _loadingMore
                  ? const Center(child: CircularProgressIndicator())
                  : OutlinedButton(
                onPressed: () => _load(more: true),
                child: const Text('Load more'),
              ),
            );
          }
          final s = _items[i];
          final details = [
            fmtDateTime(s.createdAt),
            if ((s.shopName ?? '').isNotEmpty && me.shops.length > 1) s.shopName!,
            me.paymentLabel(s.paymentMethod),
            if ((s.customerName ?? '').isNotEmpty) s.customerName!,
          ].join(' · ');
          return ListTile(
            title: Row(
              children: [
                Text(s.receiptNo),
                if (s.isVoided) ...[
                  const SizedBox(width: 8),
                  Pill('VOIDED', color: Theme.of(context).colorScheme.error),
                ],
              ],
            ),
            subtitle: Text(details),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(money(s.total),
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      decoration:
                      s.isVoided ? TextDecoration.lineThrough : null,
                    )),
                // Profit is only sent to people with costs.view.
                if (s.profit != null)
                  Text('Profit ${money(s.profit!)}',
                      style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
            onTap: () => _open(s),
          );
        },
      ),
    );
  }
}
