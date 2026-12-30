import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/format.dart';
import '../services/app_state.dart';
import '../widgets/common.dart';

/// GET /customers (needs `customers.view`). Customers are saved automatically
/// when a sale has a phone number.
class CustomersScreen extends StatefulWidget {
  const CustomersScreen({super.key});

  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  static const int _pageSize = 50;

  final _search = TextEditingController();
  List<Map<String, dynamic>> _rows = [];
  int _total = 0;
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
      final r = await api.customers(
        q: _search.text.trim(),
        limit: _pageSize,
        offset: more ? _rows.length : 0,
      );
      final rows = jrows(r['data']);
      if (!mounted) return;
      setState(() {
        _rows = more ? [..._rows, ...rows] : rows;
        _total = jnum(r['total']).round();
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

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
          child: TextField(
            style: Theme.of(context).textTheme.bodyMedium,
            controller: _search,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _load(),
            decoration: InputDecoration(
              hintText: 'Search name or phone',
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
        ),
        Expanded(child: _body(context)),
      ],
    );
  }

  Widget _body(BuildContext context) {
    if (_loading) return const Spinner();
    if (_error != null) return ErrorView(message: _error!, onRetry: _load);
    if (_rows.isEmpty) {
      return const EmptyView(
        'No customers yet.',
        icon: Icons.people_outline_rounded,
      );
    }

    final theme = Theme.of(context);

    return RefreshIndicator(
      onRefresh: () => _load(),
      child: ListView.builder(
        padding: const EdgeInsets.only(bottom: 24, top: 4),
        itemCount: _rows.length + 1,
        itemBuilder: (_, i) {
          if (i == _rows.length) {
            if (_rows.length >= _total) {
              return Padding(
                padding: const EdgeInsets.all(16),
                child: Center(
                  child: Text(
                    '$_total customers in total',
                    style: TextStyle(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              );
            }
            return Padding(
              padding: const EdgeInsets.all(16),
              child: _loadingMore
                  ? const Center(child: CircularProgressIndicator())
                  : OutlinedButton.icon(
                      onPressed: () => _load(more: true),
                      icon: const Icon(Icons.arrow_downward_rounded),
                      label: Text('Load more (${_rows.length} of $_total)'),
                    ),
            );
          }
          final c = _rows[i];
          final last = DateTime.tryParse('${c['last_purchase_at']}');
          final subtitle = [
            if ((c['phone'] ?? '').toString().isNotEmpty) '${c['phone']}',
            if ((c['shop_name'] ?? '').toString().isNotEmpty) '${c['shop_name']}',
            '${jnum(c['purchases']).round()} purchases',
            if (last != null) 'last ${fmtDate(last)}',
          ].join(' · ');

          return Card(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: theme.colorScheme.primaryContainer,
                child: Icon(
                  Icons.person_outline_rounded,
                  color: theme.colorScheme.primary,
                ),
              ),
              title: Text(
                (c['name'] ?? 'Customer').toString(),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(subtitle),
              trailing: Text(
                money(jnum(c['total_spent'])),
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
