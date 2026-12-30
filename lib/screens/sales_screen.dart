import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/api_client.dart';
import '../core/format.dart';
import '../core/theme.dart';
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
    HapticFeedback.selectionClick();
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

  String _dateGroupKey(DateTime date) {
    final now = tzNow();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    final diff = today.difference(target).inDays;

    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    return fmtDate(date);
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
                style: Theme.of(context).textTheme.bodyMedium,
                controller: _search,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _load(),
                decoration: InputDecoration(
                  hintText: 'Receipt no, customer, phone or TIN',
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
                      : IconButton(
                          icon: const Icon(Icons.arrow_forward_rounded),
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
                  child: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: DropdownButton<int?>(
                      style: Theme.of(context).textTheme.bodyMedium,
                      value: _shopId,
                      hint: const Text('All shops'),
                      items: [
                        const DropdownMenuItem<int?>(
                            value: null, child: Text('All shops')),
                        for (final s in shops)
                          DropdownMenuItem<int?>(
                              value: s.id, child: Text(titleCase(s.name))),
                      ],
                      onChanged: (v) {
                        _shopId = v;
                        _load();
                      },
                    ),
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
    if (_items.isEmpty) {
      return const EmptyView(
        'No sales found for this filter.',
        icon: Icons.receipt_long_rounded,
      );
    }

    final me = appState.me!;
    final theme = Theme.of(context);

    // Group items by date section
    final grouped = <String, List<SaleSummary>>{};
    for (final s in _items) {
      final key = _dateGroupKey(s.createdAt);
      grouped.putIfAbsent(key, () => []).add(s);
    }

    final listElements = <Widget>[];
    grouped.forEach((dateHeader, sales) {
      listElements.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
          child: Text(
            dateHeader.toUpperCase(),
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.primary,
            ),
          ),
        ),
      );
      for (final s in sales) {
        final details = [
          fmtDateTime(s.createdAt),
          if ((s.shopName ?? '').isNotEmpty && me.shops.length > 1)
            titleCase(s.shopName!),
          me.paymentLabel(s.paymentMethod),
          if ((s.customerName ?? '').isNotEmpty) s.customerName!,
        ].join(' · ');

        listElements.add(
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: ListTile(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              title: Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(s.receiptNo),
                  if (s.isVoided)
                    Pill('VOIDED', color: theme.colorScheme.error),
                ],
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  details,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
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
                        money(s.total),
                        style: theme.textTheme.titleSmall?.tabular.copyWith(
                          decoration:
                              s.isVoided ? TextDecoration.lineThrough : null,
                          color: s.isVoided ? theme.colorScheme.error : null,
                        ),
                      ),
                      if (s.profit != null)
                        Text(
                          'Profit ${money(s.profit!)}',
                          style: theme.textTheme.labelMedium?.tabular.copyWith(
                            color: Colors.green.shade700,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              onTap: () => _open(s),
            ),
          ),
        );
      }
    });

    if (_next != null) {
      listElements.add(
        Padding(
          padding: const EdgeInsets.all(16),
          child: _loadingMore
              ? const Center(child: CircularProgressIndicator())
              : OutlinedButton.icon(
                  onPressed: () => _load(more: true),
                  icon: const Icon(Icons.arrow_downward_rounded),
                  label: const Text('Load more sales'),
                ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _load(),
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: listElements,
      ),
    );
  }
}
