import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/api_client.dart';
import '../core/format.dart';
import '../services/app_state.dart';
import '../widgets/common.dart';

/// GET /reports/summary (needs `reports.view`): sales, profit and best sellers
/// for a period. Voided sales are left out by the server.
class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  int _days = 1; // 1 = today, 7, 30, or -1 = custom range
  DateTimeRange? _custom;
  int? _shopId;

  Map<String, dynamic>? _data;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  String get _from {
    if (_days == -1 && _custom != null) return apiDate(_custom!.start);
    final t = tzNow();
    final today = DateTime.utc(t.year, t.month, t.day);
    return apiDate(today.subtract(Duration(days: _days < 1 ? 0 : _days - 1)));
  }

  String get _to {
    if (_days == -1 && _custom != null) return apiDate(_custom!.end);
    return apiDate(tzNow());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final d = await api.summary(from: _from, to: _to, shopId: _shopId);
      if (mounted) setState(() => _data = d);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickRange() async {
    HapticFeedback.selectionClick();
    final now = DateTime.now();
    final r = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: now.add(const Duration(days: 1)),
      initialDateRange: _custom,
    );
    if (r == null || !mounted) return;
    if (r.end.difference(r.start).inDays > 365) {
      toast(context, 'Choose a period of up to 366 days.');
      return;
    }
    setState(() {
      _custom = r;
      _days = -1;
    });
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final me = appState.me!;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: ChipRow<int>(
                      options: const [
                        (1, 'Today'),
                        (7, '7 days'),
                        (30, '30 days')
                      ],
                      selected: _days,
                      onSelected: (v) {
                        _days = v;
                        _load();
                      },
                    ),
                  ),
                  IconButton(
                    tooltip: 'Choose dates',
                    icon: Icon(
                      Icons.date_range_rounded,
                      color: _days == -1
                          ? Theme.of(context).colorScheme.primary
                          : null,
                    ),
                    onPressed: _pickRange,
                  ),
                ],
              ),
              if (_days == -1 && _custom != null)
                Padding(
                  padding: const EdgeInsets.only(left: 4, top: 2),
                  child: Text(
                    '${fmtApiDate(_from)} to ${fmtApiDate(_to)}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              if (me.shops.length > 1 && me.user.shopId == null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: DropdownButton<int?>(
                    value: _shopId,
                    items: [
                      const DropdownMenuItem<int?>(
                          value: null, child: Text('All shops')),
                      for (final s in me.shops)
                        DropdownMenuItem<int?>(
                            value: s.id, child: Text(s.name)),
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
    if (_loading && _data == null) return const Spinner();
    if (_error != null && _data == null) {
      return ErrorView(message: _error!, onRetry: _load);
    }
    final d = _data;
    if (d == null) return const SizedBox.shrink();

    final me = appState.me!;
    final theme = Theme.of(context);
    final totals = jmap(d['totals']);
    final daily = jrows(d['daily']);
    final top = jrows(d['top_products']);
    final byMethod = jrows(d['by_payment_method']);
    final byShop = jrows(d['by_shop']);
    final alerts = jmap(d['stock_alerts']);
    final vat = me.business.vatRegistered;
    final maxRevenue = daily.fold<double>(
        0, (m, r) => jnum(r['revenue']) > m ? jnum(r['revenue']) : m);

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 32),
        children: [
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 2.1,
            mainAxisSpacing: 6,
            crossAxisSpacing: 6,
            children: [
              StatTile('Sales', '${jnum(totals['sales']).round()}'),
              StatTile('Revenue', money(jnum(totals['revenue']))),
              if (vat) StatTile('VAT', money(jnum(totals['vat']))),
              StatTile('Net revenue (excl. VAT)',
                  money(jnum(totals['net_revenue']))),
              if (jhas(totals, 'cost'))
                StatTile('Cost of goods', money(jnum(totals['cost']))),
              if (jhas(totals, 'profit'))
                StatTile('Profit', money(jnum(totals['profit'])),
                    color: jnum(totals['profit']) >= 0
                        ? Colors.green.shade700
                        : Colors.red.shade700),
              StatTile('Average sale', money(jnum(totals['average_sale']))),
            ],
          ),
          if (jnum(alerts['low_stock']) > 0 || jnum(alerts['out_of_stock']) > 0)
            Card(
              margin: const EdgeInsets.only(top: 12),
              color: theme.colorScheme.tertiaryContainer,
              child: ListTile(
                leading: const Icon(Icons.warning_amber_rounded),
                title: Text(
                  '${jnum(alerts['low_stock']).round()} low on stock · ${jnum(alerts['out_of_stock']).round()} out of stock',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          if (daily.length > 1) ...[
            const SectionTitle('Day by day'),
            Card(
              elevation: 0,
              color: theme.colorScheme.surfaceContainerLow,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    for (final r in daily)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 52,
                              child: Text(
                                (r['date']?.toString() ?? '').length >= 10
                                    ? '${r['date'].toString().substring(8, 10)}/${r['date'].toString().substring(5, 7)}'
                                    : '',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            Expanded(
                              child: LinearProgressIndicator(
                                value: maxRevenue == 0
                                    ? 0
                                    : jnum(r['revenue']) / maxRevenue,
                                minHeight: 12,
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                            SizedBox(
                              width: 100,
                              child: Text(
                                money(jnum(r['revenue'])),
                                textAlign: TextAlign.end,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  fontFeatures: [
                                    FontFeature.tabularFigures()
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
          if (top.isNotEmpty) ...[
            const SectionTitle('Best sellers'),
            Card(
              elevation: 0,
              color: theme.colorScheme.surfaceContainerLow,
              child: ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: top.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (_, i) {
                  final r = top[i];
                  return ListTile(
                    title: Text('${r['name']}',
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(
                      '${qtyText(jnum(r['qty']))} ${r['unit'] ?? ''} · ${jnum(r['sales']).round()} sales'
                      '${jhas(r, 'profit') ? ' · profit ${money(jnum(r['profit']))}' : ''}',
                    ),
                    trailing: Text(
                      money(jnum(r['revenue'])),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
          if (byMethod.isNotEmpty) ...[
            const SectionTitle('By payment method'),
            Card(
              elevation: 0,
              color: theme.colorScheme.surfaceContainerLow,
              child: ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: byMethod.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (_, i) {
                  final r = byMethod[i];
                  return ListTile(
                    title: Text(me.paymentLabel('${r['payment_method']}'),
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('${jnum(r['sales']).round()} sales'),
                    trailing: Text(
                      money(jnum(r['revenue'])),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
          if (byShop.isNotEmpty) ...[
            const SectionTitle('By shop'),
            Card(
              elevation: 0,
              color: theme.colorScheme.surfaceContainerLow,
              child: ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: byShop.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (_, i) {
                  final r = byShop[i];
                  return ListTile(
                    title: Text('${r['name']}',
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('${jnum(r['sales']).round()} sales'
                        '${jhas(r, 'profit') ? ' · profit ${money(jnum(r['profit']))}' : ''}'),
                    trailing: Text(
                      money(jnum(r['revenue'])),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}
