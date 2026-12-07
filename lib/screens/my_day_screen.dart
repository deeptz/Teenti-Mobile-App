import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/format.dart';
import '../models/models.dart';
import '../services/app_state.dart';
import '../widgets/common.dart';

/// GET /reports/my-day (needs `sell`): the signed-in person's own sales for
/// one day. A cashier's end-of-shift screen.
class MyDayScreen extends StatefulWidget {
  const MyDayScreen({super.key});

  @override
  State<MyDayScreen> createState() => _MyDayScreenState();
}

class _MyDayScreenState extends State<MyDayScreen> {
  late DateTime _date = _today();
  Map<String, dynamic>? _data;
  bool _loading = true;
  String? _error;

  static DateTime _today() {
    final t = tzNow();
    return DateTime.utc(t.year, t.month, t.day);
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final d = await api.myDay(date: apiDate(_date));
      if (mounted) setState(() => _data = d);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _shift(int days) {
    final next = _date.add(Duration(days: days));
    if (next.isAfter(_today())) return;
    setState(() => _date = next);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final me = appState.me!;
    final isToday = !_date.isBefore(_today());

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                  icon: const Icon(Icons.chevron_left),
                  onPressed: () => _shift(-1)),
              Text(isToday ? 'Today · ${fmtApiDate(apiDate(_date))}' : fmtApiDate(apiDate(_date)),
                  style: Theme.of(context).textTheme.titleMedium),
              IconButton(
                  icon: const Icon(Icons.chevron_right),
                  onPressed: isToday ? null : () => _shift(1)),
            ],
          ),
        ),
        Expanded(
          child: _loading && _data == null
              ? const Spinner()
              : _error != null && _data == null
              ? ErrorView(message: _error!, onRetry: _load)
              : _content(context, me),
        ),
      ],
    );
  }

  Widget _content(BuildContext context, Me me) {
    final d = _data ?? <String, dynamic>{};
    final methods = jrows(d['by_payment_method']);
    final cash = methods.where((r) => r['payment_method'] == 'cash').toList();

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 2.3,
            mainAxisSpacing: 4,
            crossAxisSpacing: 4,
            children: [
              StatTile('My sales', '${jnum(d['sales']).round()}'),
              StatTile('Revenue', money(jnum(d['revenue']))),
              StatTile('Voided', '${jnum(d['voided']).round()}'),
            ],
          ),
          if (cash.isNotEmpty)
            Card(
              color: Theme.of(context).colorScheme.primaryContainer,
              child: ListTile(
                leading: const Icon(Icons.payments_outlined),
                title: const Text('Cash that should be in your drawer'),
                trailing: Text(money(jnum(cash.first['revenue'])),
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            ),
          const SectionTitle('By payment method'),
          if (methods.isEmpty) const Text('No sales on this day.'),
          for (final r in methods)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(me.paymentLabel('${r['payment_method']}')),
              subtitle: Text('${jnum(r['sales']).round()} sales'),
              trailing: Text(money(jnum(r['revenue']))),
            ),
        ],
      ),
    );
  }
}
