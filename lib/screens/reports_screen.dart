import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/api_client.dart';
import '../core/format.dart';
import '../core/i18n.dart';
import '../core/theme.dart';
import '../services/app_state.dart';
import '../widgets/common.dart';
import '../widgets/day_chart.dart';
import '../widgets/shop_picker.dart';
import 'stock_alerts_screen.dart';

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
  List<DayBar> _bars = const [];

  /// The period of the numbers on the screen, not of a choice still loading.
  int _shownDays = 1;
  bool _allProducts = false;

  /// Only the answer to the last question counts, also when an earlier one
  /// arrives later.
  int _request = 0;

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
    final request = ++_request;
    final days = _days;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final d = await api.summary(
        from: _from,
        to: _to,
        // Someone who belongs to a shop only asks for that shop.
        shopId: appState.me?.user.shopId ?? _shopId,
      );
      if (!mounted || request != _request) return;
      setState(() {
        _data = d;
        _shownDays = days;
        _bars = dayBars({
          for (final r in jrows(d['daily'])) '${r['date']}': jnum(r['revenue']),
        });
      });
    } on ApiException catch (e) {
      if (mounted && request == _request) setState(() => _error = e.message);
    } finally {
      if (mounted && request == _request) setState(() => _loading = false);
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
      toast(context, tr('Choose a period of up to 366 days.'));
      return;
    }
    setState(() {
      _custom = r;
      _days = -1;
    });
    _load();
  }

  Future<void> _openAlerts(String status) async {
    HapticFeedback.selectionClick();
    await Navigator.of(context).push<void>(MaterialPageRoute<void>(
      builder: (_) => StockAlertsScreen(
        shopId: appState.me?.user.shopId ?? _shopId,
        status: status,
      ),
    ));
    if (mounted) _load(); // something may have been restocked
  }

  String get _revenueLabel => switch (_shownDays) {
        1 => tr('Revenue today'),
        -1 => tr('Revenue in this period'),
        _ => trf('Revenue in the last {n} days', {'n': _shownDays}),
      };

  @override
  Widget build(BuildContext context) {
    final me = appState.me!;
    final theme = Theme.of(context);
    final custom = _days == -1 && _custom != null;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
          child: Row(
            children: [
              Expanded(
                child: ChipRow<int>(
                  options: [
                    (1, tr('Today')),
                    (7, tr('7 days')),
                    (30, tr('30 days')),
                  ],
                  selected: _days,
                  onSelected: (v) {
                    _days = v;
                    _load();
                  },
                ),
              ),
              IconButton(
                tooltip: tr('Choose dates'),
                icon: Icon(
                  Icons.date_range_rounded,
                  color: custom ? theme.colorScheme.primary : null,
                ),
                onPressed: _pickRange,
              ),
            ],
          ),
        ),
        if (custom)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '${fmtApiDate(_from)} ${tr('to')} ${fmtApiDate(_to)}',
                style: theme.textTheme.titleSmall,
              ),
            ),
          ),
        if (me.shops.length > 1 && me.user.shopId == null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: ShopPicker(
              shops: me.shops,
              selected: _shopId,
              onSelected: (v) {
                _shopId = v;
                _load();
              },
            ),
          ),
        // Always the same height, so nothing jumps while loading.
        SizedBox(
          height: 2,
          child: _loading && _data != null
              ? const LinearProgressIndicator()
              : null,
        ),
        Expanded(child: _body(context)),
      ],
    );
  }

  Widget _card(Widget child) => Card(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        clipBehavior: Clip.antiAlias,
        child: child,
      );

  /// A label with its amount on the right. The amount is bold; the label only
  /// for the [strong] line, which is also a size larger.
  Widget _line(String label, double amount, {bool strong = false, Color? color}) {
    final theme = Theme.of(context);
    final text = theme.textTheme;
    return Padding(
      padding: EdgeInsets.only(top: strong ? 10 : 5, bottom: 5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: strong
                  ? text.titleMedium
                  : text.bodyMedium
                      ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ),
          const SizedBox(width: 12),
          // Shrinks with large system text, so the label keeps its room.
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width * 0.45,
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                money(amount),
                style: (strong ? text.titleMedium : text.titleSmall)
                    ?.tabular
                    .copyWith(color: color),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(String title, String details, double amount) => ListTile(
        title: Text(title),
        subtitle: Text(details),
        trailing: Text(
          money(amount),
          style: Theme.of(context).textTheme.titleSmall?.tabular,
        ),
      );

  String _sales(Map<String, dynamic> r) {
    final n = jnum(r['sales']).round();
    return n == 1 ? tr('1 sale') : trf('{n} sales', {'n': n});
  }

  /// The server leaves cost and profit out for people without `costs.view`.
  /// This hides them too if it ever sends them (docs/permissions-api.md).
  bool get _canSeeCosts => appState.can('costs.view');

  String _profit(Map<String, dynamic> r) =>
      _canSeeCosts && jhas(r, 'profit')
          ? ' · ${tr('profit')} ${money(jnum(r['profit']))}'
          : '';

  Widget _body(BuildContext context) {
    // Not the old numbers under a newly chosen period.
    if (_error != null) return ErrorView(message: _error!, onRetry: _load);
    final d = _data;
    if (d == null) return const Spinner();

    final me = appState.me!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final totals = jmap(d['totals']);
    final top = jrows(d['top_products']);
    final byMethod = jrows(d['by_payment_method']);
    final byShop = jrows(d['by_shop']);
    final alerts = jmap(d['stock_alerts']);
    final low = jnum(alerts['low_stock']).round();
    final out = jnum(alerts['out_of_stock']).round();

    // Who may load products (see AppState.loadProducts).
    final canSeeStock =
        me.can('sell') || me.can('products.edit') || me.can('stock.edit');

    final revenue = jnum(totals['revenue']);
    final profit = jnum(totals['profit']);
    final hasCost = _canSeeCosts && jhas(totals, 'cost');
    final hasProfit = _canSeeCosts && jhas(totals, 'profit');
    final hasVat = me.business.vatRegistered || jnum(totals['vat']) != 0;
    final dark = theme.brightness == Brightness.dark;
    final good = dark ? Colors.green.shade300 : Colors.green.shade700;
    final bad = dark ? Colors.red.shade300 : Colors.red.shade700;

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          _card(Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                HeroStat(
                  _revenueLabel,
                  money(revenue),
                  caption: _sales(totals),
                ),
                if (hasVat || hasCost || hasProfit) const SizedBox(height: 12),
                if (hasVat) ...[
                  _line(tr('VAT'), jnum(totals['vat'])),
                  _line(tr('Revenue without VAT'), jnum(totals['net_revenue'])),
                ],
                if (hasCost) _line(tr('Cost of goods'), jnum(totals['cost'])),
                if (hasProfit)
                  _line(tr('Profit'), profit,
                      strong: true, color: profit >= 0 ? good : bad),
              ],
            ),
          )),
          if (low > 0 || out > 0) ...[
            const SizedBox(height: 12),
            Card(
              elevation: 0,
              margin: EdgeInsets.zero,
              color: scheme.tertiaryContainer,
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                leading: const Icon(Icons.warning_amber_rounded),
                title: Text([
                  if (out > 0) trf('{n} out of stock', {'n': out}),
                  if (low > 0) trf('{n} low on stock', {'n': low}),
                ].join(' · ')),
                trailing: canSeeStock
                    ? const Icon(Icons.chevron_right_rounded, size: 20)
                    : null,
                onTap: canSeeStock
                    ? () => _openAlerts(low > 0 ? 'low_stock' : 'out_of_stock')
                    : null,
              ),
            ),
          ],
          if (_bars.length > 1) ...[
            SectionTitle(
                _bars.first.from == _bars.first.to ? tr('Day by day') : tr('Week by week')),
            _card(Padding(
              padding: const EdgeInsets.all(16),
              child: DayChart(bars: _bars),
            )),
          ],
          if (top.isNotEmpty) ...[
            SectionTitle(tr('Best sellers')),
            _card(Column(
              children: [
                ...RowDivider.between([
                  for (final r in _allProducts ? top : top.take(5))
                    _row(
                      '${r['name']}',
                      '${qtyText(jnum(r['qty']))} ${r['unit'] ?? ''}',
                      jnum(r['revenue']),
                    ),
                ]),
                if (top.length > 5)
                  TextButton(
                    onPressed: () =>
                        setState(() => _allProducts = !_allProducts),
                    child: Text(
                        _allProducts ? tr('Show fewer') : trf('Show all {n}', {'n': top.length})),
                  ),
              ],
            )),
          ],
          if (byMethod.isNotEmpty) ...[
            SectionTitle(tr('Payment methods')),
            _card(Column(
              children: RowDivider.between([
                for (final r in byMethod)
                  _row(tr(me.paymentLabel('${r['payment_method']}')), _sales(r),
                      jnum(r['revenue'])),
              ]),
            )),
          ],
          // With one shop it only repeats the total.
          if (byShop.length > 1) ...[
            SectionTitle(tr('Shops')),
            _card(Column(
              children: RowDivider.between([
                for (final r in byShop)
                  _row(titleCase('${r['name']}'), '${_sales(r)}${_profit(r)}',
                      jnum(r['revenue'])),
              ]),
            )),
          ],
        ],
      ),
    );
  }
}
