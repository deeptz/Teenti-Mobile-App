import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/format.dart';
import '../models/models.dart';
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
  String _status = '';
  String _source = '';
  int _days = 0; // 0 = all time

  Map<String, dynamic>? _balance;
  List<Map<String, dynamic>> _rows = [];
  Map<String, dynamic> _totals = {};
  int _offset = 0;
  bool _hasMore = false;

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
      if (!more) {
        final b = await api.collectionsBalance();
        if (mounted) setState(() => _balance = b);
      }
      final offset = more ? _offset + _pageSize : 0;
      final r = await api.collections(
        status: _status,
        source: _source,
        from: _from,
        to: _to,
        q: _search.text.trim(),
        limit: _pageSize,
        offset: offset,
      );
      final rows = jrows(r['data']);
      if (!mounted) return;
      setState(() {
        _rows = more ? [..._rows, ...rows] : rows;
        _totals = jmap(r['totals']);
        _offset = offset;
        _hasMore = rows.length >= _pageSize;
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

  Color _statusColor(String s) => switch (s) {
        'succeeded' => Colors.green.shade700,
        'failed' => Colors.red.shade700,
        'cancelled' => Colors.grey.shade700,
        _ => Colors.orange.shade800,
      };

  @override
  Widget build(BuildContext context) {
    if (_loading && _balance == null) return const Spinner();
    if (_error != null && _balance == null) {
      return ErrorView(message: _error!, onRetry: _load);
    }
    final me = appState.me;
    if (me == null) return const SizedBox.shrink(); // signing out
    final b = _balance ?? <String, dynamic>{};
    final today = jmap(b['today']);
    final month = jmap(b['month']);
    final pending = jmap(b['pending']);
    final theme = Theme.of(context);

    return RefreshIndicator(
      onRefresh: () => _load(),
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Card(
            color: theme.colorScheme.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Balance',
                    style: TextStyle(
                      fontSize: 12,
                      color: theme.colorScheme.onPrimaryContainer
                          .withValues(alpha: 0.7),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    money(jnum(b['balance'])),
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.onPrimaryContainer,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Collected ${money(jnum(b['collected']))} · Fees ${money(jnum(b['fees']))} · ${jnum(b['count']).round()} payments',
                    style: TextStyle(
                      fontSize: 12,
                      color: theme.colorScheme.onPrimaryContainer,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 2.1,
            mainAxisSpacing: 6,
            crossAxisSpacing: 6,
            children: [
              StatTile('Today (net)',
                  '${money(jnum(today['net']))} · ${jnum(today['count']).round()}'),
              StatTile('This month (net)',
                  '${money(jnum(month['net']))} · ${jnum(month['count']).round()}'),
              if (jnum(pending['count']) > 0)
                StatTile('Pending',
                    '${money(jnum(pending['amount']))} · ${jnum(pending['count']).round()}'),
            ],
          ),
          const SectionTitle('Payments'),
          TextField(
            style: Theme.of(context).textTheme.bodyMedium,
            controller: _search,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _load(),
            decoration: InputDecoration(
              hintText: 'Phone, reference or receipt',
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
              (0, 'All')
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
              ('succeeded', 'Succeeded'),
              ('pending', 'Pending'),
              ('failed', 'Failed'),
              ('cancelled', 'Cancelled'),
            ],
            selected: _status,
            onSelected: (v) {
              _status = v;
              _load();
            },
          ),
          const SizedBox(height: 4),
          ChipRow<String>(
            options: const [
              ('', 'Any source'),
              ('till', 'Till'),
              ('api', 'Other systems')
            ],
            selected: _source,
            onSelected: (v) {
              _source = v;
              _load();
            },
          ),
          if (_totals.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                '${jnum(_totals['count']).round()} payments · collected ${money(jnum(_totals['collected']))} · fees ${money(jnum(_totals['fees']))} · net ${money(jnum(_totals['net']))}',
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          if (_loading)
            const Padding(padding: EdgeInsets.all(24), child: Spinner())
          else if (_error != null)
            ErrorView(message: _error!, onRetry: _load)
          else if (_rows.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: EmptyView(
                'No payments found.',
                icon: Icons.account_balance_wallet_outlined,
              ),
            )
          else ...[
            for (final r in _rows) _row(context, r, me.mobileMoney),
            if (_hasMore)
              Padding(
                padding: const EdgeInsets.all(16),
                child: _loadingMore
                    ? const Center(child: CircularProgressIndicator())
                    : OutlinedButton.icon(
                        onPressed: () => _load(more: true),
                        icon: const Icon(Icons.arrow_downward_rounded),
                        label: const Text('Load more'),
                      ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _row(BuildContext context, Map<String, dynamic> r, MobileMoney mm) {
    final status = '${r['status']}';
    final created = DateTime.tryParse('${r['created_at']}');
    final details = [
      mm.networkLabel('${r['network']}'),
      if ((r['phone'] ?? '').toString().isNotEmpty) '${r['phone']}',
      if (r['receipt_no'] != null) '${r['receipt_no']}',
      if ((r['shop_name'] ?? '').toString().isNotEmpty) '${r['shop_name']}',
      if (created != null) fmtDateTime(created),
    ].join(' · ');
    final extra = [
      if (r['network_receipt'] != null) 'Ref ${r['network_receipt']}',
      if (jnum(r['fee']) > 0) 'Fee ${money(jnum(r['fee']))}',
      if (status == 'succeeded')
        'You receive ${money(jnum(r['business_receives']))}',
      if (r['failure_reason'] != null) '${r['failure_reason']}',
    ].join(' · ');

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: ListTile(
        title: Row(
          children: [
            Text(
              money(jnum(r['amount'])),
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(width: 8),
            Pill(status, color: _statusColor(status)),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(extra.isEmpty ? details : '$details\n$extra'),
        ),
        isThreeLine: extra.isNotEmpty,
      ),
    );
  }
}
