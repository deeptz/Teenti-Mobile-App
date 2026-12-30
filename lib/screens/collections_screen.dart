import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/api_client.dart';
import '../core/format.dart';
import '../core/i18n.dart';
import '../core/theme.dart';
import '../services/app_state.dart';
import '../widgets/common.dart';

/// Mobile money received through Teenti: GET /collections/balance and
/// GET /collections (needs `collections.view`).
class CollectionsScreen extends StatefulWidget {
  const CollectionsScreen({super.key});

  @override
  State<CollectionsScreen> createState() => _CollectionsScreenState();
}

class _CollectionsScreenState extends State<CollectionsScreen> {
  static const int _pageSize = 50;

  final _search = TextEditingController();
  int _days = 0; // 1 = today, 7, 30, 0 = all time
  String _status = '';
  String _source = '';
  Timer? _debounce;

  Map<String, dynamic>? _balance;

  /// Null until the first payments have been loaded.
  List<Map<String, dynamic>>? _rows;
  Map<String, dynamic> _totals = {};
  bool _hasMore = false;

  bool _loading = true;
  bool _loadingMore = false;
  bool _moreFailed = false;
  String? _error;

  /// Only the answer to the last question counts, also when an earlier one
  /// arrives later.
  int _request = 0;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void dispose() {
    _debounce?.cancel();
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

  bool get _filtered =>
      _days != 0 ||
      _status.isNotEmpty ||
      _source.isNotEmpty ||
      _search.text.trim().isNotEmpty;

  /// The balance doesn't follow the filters, so they don't load it again.
  Future<void> _refresh() => Future.wait([_loadBalance(), _load()]);

  Future<void> _loadBalance() async {
    try {
      final b = await api.collectionsBalance();
      if (mounted) setState(() => _balance = b);
    } on ApiException catch (e) {
      // Without the payments, their own error is already on the screen.
      if (mounted && _rows != null) toast(context, e.message);
    }
  }

  Future<void> _load({bool more = false}) async {
    _debounce?.cancel();
    final request = ++_request;
    setState(() {
      _loadingMore = more;
      _loading = !more;
      _moreFailed = false;
      if (!more) _error = null;
    });
    try {
      final before = more ? _rows! : const <Map<String, dynamic>>[];
      final r = await api.collections(
        status: _status,
        source: _source,
        from: _from,
        to: _to,
        q: _search.text.trim(),
        limit: _pageSize,
        offset: before.length,
      );
      if (!mounted || request != _request) return;
      final rows = jrows(r['data']);
      setState(() {
        _rows = [...before, ...rows];
        _totals = jmap(r['totals']);
        _hasMore = rows.length >= _pageSize;
      });
    } on ApiException catch (e) {
      if (!mounted || request != _request) return;
      if (more) {
        // Keep the payments that are there, and offer to try again.
        setState(() => _moreFailed = true);
        toast(context, e.message);
      } else {
        setState(() => _error = e.message);
      }
    } finally {
      if (mounted && request == _request) {
        setState(() {
          _loading = false;
          _loadingMore = false;
        });
      }
    }
  }

  /// The end of the list came near the screen.
  void _reachedEnd() {
    if (!mounted || !_hasMore) return;
    if (_loading || _loadingMore || _moreFailed) return;
    _load(more: true);
  }

  void _searchChanged(String _) {
    setState(() {}); // shows or hides the clear button
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), _load);
  }

  static bool _received(Map<String, dynamic> r) => r['status'] == 'succeeded';

  String _statusLabel(String status) => switch (status) {
        'succeeded' => tr('Received'),
        'pending' => tr('Waiting'),
        'failed' => tr('Failed'),
        'cancelled' => tr('Cancelled'),
        _ => status,
      };

  Color _statusColor(ThemeData theme, String status) {
    final dark = theme.brightness == Brightness.dark;
    return switch (status) {
      'succeeded' => dark ? Colors.green.shade300 : Colors.green.shade700,
      'failed' => theme.colorScheme.error,
      'cancelled' => theme.colorScheme.onSurfaceVariant,
      _ => dark ? Colors.orange.shade300 : Colors.orange.shade800,
    };
  }

  String _payments(dynamic count) {
    final n = jnum(count).round();
    return n == 1 ? tr('1 payment') : trf('{n} payments', {'n': n});
  }

  @override
  Widget build(BuildContext context) {
    if (appState.me == null) return const SizedBox.shrink(); // signing out
    final theme = Theme.of(context);
    final rows = _rows;
    if (rows == null) {
      return _error != null
          ? ErrorView(message: _error!, onRetry: _refresh)
          : const Spinner();
    }

    // Slivers, so only the payments near the screen are built.
    return RefreshIndicator(
      onRefresh: _refresh,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            sliver: SliverList.list(
              children: [
                if (_balance != null) ...[
                  _balanceCard(theme, _balance!),
                  const SizedBox(height: 16),
                ],
                _searchField(theme),
                const SizedBox(height: 4),
                _filters(theme),
                // Always the same height, so nothing jumps while loading.
                SizedBox(
                  height: 2,
                  child: _loading ? const LinearProgressIndicator() : null,
                ),
                // Without a filter it only repeats the balance.
                if (_filtered && _error == null && rows.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      [
                        _payments(_totals['count']),
                        if (jnum(_totals['net']) > 0)
                          trf('you receive {amount}',
                              {'amount': money(jnum(_totals['net']))}),
                      ].join(' · '),
                      style: theme.textTheme.bodySmall?.tabular.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (_error != null)
            SliverToBoxAdapter(
              child: ErrorView(message: _error!, onRetry: _load),
            )
          else if (rows.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: EmptyView(
                  _filtered ? tr('No payments found.') : tr('No payments yet.'),
                  icon: Icons.account_balance_wallet_outlined,
                ),
              ),
            )
          else
            ..._byDay(theme, rows),
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ],
      ),
    );
  }

  Widget _balanceCard(ThemeData theme, Map<String, dynamic> b) {
    final pending = jmap(b['pending']);

    Widget line(String label, double amount) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
              ),
              const SizedBox(width: 12),
              _amount(theme, money(amount)),
            ],
          ),
        );

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            HeroStat(
              tr('Balance'),
              money(jnum(b['balance'])),
              caption: trf('Collected {amount} · Fees {fees}', {
                'amount': money(jnum(b['collected'])),
                'fees': money(jnum(b['fees'])),
              }),
            ),
            const SizedBox(height: 12),
            line(tr('Today, after fees'), jnum(jmap(b['today'])['net'])),
            line(tr('This month, after fees'), jnum(jmap(b['month'])['net'])),
            if (jnum(pending['count']) > 0)
              line(tr('Waiting for customers'), jnum(pending['amount'])),
          ],
        ),
      ),
    );
  }

  Widget _searchField(ThemeData theme) => TextField(
        style: theme.textTheme.bodyMedium,
        controller: _search,
        textInputAction: TextInputAction.search,
        onChanged: _searchChanged,
        onSubmitted: (_) => _load(),
        decoration: InputDecoration(
          hintText: tr('Phone, reference or receipt'),
          prefixIcon: const Icon(Icons.search_rounded),
          isDense: true,
          suffixIcon: _search.text.isEmpty
              ? null
              : IconButton(
                  tooltip: tr('Clear'),
                  icon: const Icon(Icons.clear_rounded),
                  onPressed: () {
                    _search.clear();
                    _load();
                  },
                ),
        ),
      );

  Widget _filters(ThemeData theme) => Row(
        children: [
          Expanded(
            child: ChipRow<int>(
              options: [
                (0, tr('All')), // first, because the page opens with it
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
          _moreFilters(theme),
        ],
      );

  /// Status and source: rarely changed, so behind one icon. It is colored
  /// while some payments are left out.
  Widget _moreFilters(ThemeData theme) {
    PopupMenuItem<VoidCallback> item(
            String label, bool checked, VoidCallback choose) =>
        CheckedPopupMenuItem(
          value: choose,
          checked: checked,
          child: Text(label, style: theme.textTheme.bodyMedium),
        );

    return PopupMenuButton<VoidCallback>(
      tooltip: tr('Filter'),
      position: PopupMenuPosition.under,
      icon: Icon(
        Icons.filter_list_rounded,
        color: _status.isEmpty && _source.isEmpty
            ? null
            : theme.colorScheme.primary,
      ),
      onSelected: (choose) {
        HapticFeedback.selectionClick();
        choose();
        _load();
      },
      itemBuilder: (_) => [
        item(tr('All payments'), _status.isEmpty, () => _status = ''),
        for (final s in const ['succeeded', 'pending', 'failed', 'cancelled'])
          item(_statusLabel(s), _status == s, () => _status = s),
        const PopupMenuDivider(),
        for (final (value, label) in [
          ('', tr('From anywhere')),
          ('till', tr('From the till')),
          ('api', tr('From other systems')),
        ])
          item(label, _source == value, () => _source = value),
      ],
    );
  }

  /// One box per day, with a line between its payments.
  List<Widget> _byDay(ThemeData theme, List<Map<String, dynamic>> rows) {
    final days = <String, List<Map<String, dynamic>>>{};
    for (final r in rows) {
      final date = DateTime.tryParse('${r['created_at']}');
      days.putIfAbsent(date == null ? '' : dayLabel(date), () => []).add(r);
    }
    return [
      for (final MapEntry(key: day, value: payments) in days.entries) ...[
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverToBoxAdapter(
            child: DayHeader(
              day,
              // No total for a day without money received, nor for the last
              // day while it may go on in the payments not loaded yet.
              total: !payments.any(_received) ||
                      _hasMore && day == days.keys.last
                  ? null
                  : payments
                      .where(_received)
                      .fold<double>(0, (sum, r) => sum + jnum(r['amount'])),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: DecoratedSliver(
            decoration: ShapeDecoration(
              color: theme.cardTheme.color ??
                  theme.colorScheme.surfaceContainerLow,
              shape: theme.cardTheme.shape ??
                  RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
            ),
            sliver: SliverList.separated(
              itemCount: payments.length,
              separatorBuilder: (_, _) => const RowDivider(),
              // Its own Material: the tap effect shows above the color.
              itemBuilder: (_, i) => Material(
                type: MaterialType.transparency,
                child: _row(theme, payments[i]),
              ),
            ),
          ),
        ),
      ],
      // Built only when it comes near the screen: that loads the next page.
      SliverList.builder(
        itemCount: _hasMore ? 1 : 0,
        itemBuilder: (_, _) {
          WidgetsBinding.instance.addPostFrameCallback((_) => _reachedEnd());
          return Padding(
            padding: const EdgeInsets.all(16),
            child: _moreFailed
                ? OutlinedButton(
                    onPressed: () => _load(more: true),
                    child: Text(tr('Try again')),
                  )
                : const Center(child: CircularProgressIndicator()),
          );
        },
      ),
    ];
  }

  /// Shrinks to fit the row with large system text.
  Widget _amount(ThemeData theme, String text,
          {bool struck = false, double part = 0.4}) =>
      ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * part,
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            text,
            style: theme.textTheme.titleSmall?.tabular.copyWith(
              decoration: struck ? TextDecoration.lineThrough : null,
              color: struck ? theme.colorScheme.onSurfaceVariant : null,
            ),
          ),
        ),
      );

  static String? _text(dynamic v) {
    final s = '${v ?? ''}'.trim();
    return s.isEmpty ? null : s;
  }

  Widget _row(ThemeData theme, Map<String, dynamic> r) {
    final me = appState.me!;
    final status = '${r['status']}';
    final date = DateTime.tryParse('${r['created_at']}');
    final network = me.mobileMoney.networkLabel('${r['network']}');
    final shop = _text(r['shop_name']);

    return ListTile(
      horizontalTitleGap: 12,
      leading: Semantics(
        label: network,
        child: NetworkLogo('${r['network']}'),
      ),
      title: Wrap(
        spacing: 8,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(_text(r['phone']) ?? network),
          // Nearly all are received: only the others need a word.
          if (status != 'succeeded')
            Pill(_statusLabel(status), color: _statusColor(theme, status)),
        ],
      ),
      subtitle: Text([
        if (date != null) fmtDateTime(date).substring(11), // day in the header
        ?_text(r['receipt_no']),
        if (shop != null && me.shops.length > 1) titleCase(shop),
      ].join(' · ')),
      trailing: _amount(
        theme,
        money(jnum(r['amount'])),
        struck: status == 'failed' || status == 'cancelled',
        part: 0.28, // the phone number needs the room
      ),
      onTap: () => _open(r),
    );
  }

  /// Everything about one payment: the fee, the references, what went wrong.
  Future<void> _open(Map<String, dynamic> r) => showAppBottomSheet<void>(
        context: context,
        builder: (ctx) {
          final theme = Theme.of(ctx);
          final status = '${r['status']}';
          final date = DateTime.tryParse('${r['created_at']}');
          final shop = _text(r['shop_name']);
          final reason = _text(r['failure_reason']);

          Widget line(String label, String? value) => value == null
              ? const SizedBox.shrink()
              : Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 2,
                        child: Text(
                          label,
                          style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 3,
                        child: Text(
                          value,
                          textAlign: TextAlign.end,
                          style: theme.textTheme.titleSmall?.tabular,
                        ),
                      ),
                    ],
                  ),
                );

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  money(jnum(r['amount'])),
                  style: theme.textTheme.headlineMedium?.tabular,
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Pill(_statusLabel(status),
                      color: _statusColor(theme, status)),
                ),
                if (reason != null) ...[
                  const SizedBox(height: 8),
                  Text(reason, style: theme.textTheme.bodyMedium),
                ],
                const SizedBox(height: 12),
                if (jnum(r['fee']) > 0)
                  line(tr('Fee'), money(jnum(r['fee']))),
                if (_received(r))
                  line(tr('You receive'),
                      money(jnum(r['business_receives']))),
                line(tr('Phone number'), _text(r['phone'])),
                line(tr('Network'),
                    appState.me?.mobileMoney.networkLabel('${r['network']}')),
                line(tr('Reference'), _text(r['network_receipt'])),
                line(tr('Receipt'), _text(r['receipt_no'])),
                line(tr('Shop'), shop == null ? null : titleCase(shop)),
                line(tr('Date'), date == null ? null : fmtDateTime(date)),
              ],
            ),
          );
        },
      );
}
