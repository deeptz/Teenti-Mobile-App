import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
    HapticFeedback.selectionClick();
    final next = _date.add(Duration(days: days));
    if (next.isAfter(_today())) return;
    setState(() => _date = next);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final me = appState.me!;
    final isToday = !_date.isBefore(_today());
    final theme = Theme.of(context);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
          child: Card(
            elevation: 0,
            color: theme.colorScheme.surfaceContainerLow,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left_rounded),
                    onPressed: () => _shift(-1),
                  ),
                  Text(
                    isToday
                        ? 'Today · ${fmtApiDate(apiDate(_date))}'
                        : fmtApiDate(apiDate(_date)),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right_rounded),
                    onPressed: isToday ? null : () => _shift(1),
                  ),
                ],
              ),
            ),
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
    final theme = Theme.of(context);

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 2.1,
            mainAxisSpacing: 6,
            crossAxisSpacing: 6,
            children: [
              StatTile('My sales', '${jnum(d['sales']).round()}'),
              StatTile('Revenue', money(jnum(d['revenue']))),
              StatTile('Voided', '${jnum(d['voided']).round()}'),
            ],
          ),
          if (cash.isNotEmpty) ...[
            const SizedBox(height: 8),
            Card(
              color: theme.colorScheme.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.payments_rounded,
                        color: theme.colorScheme.primary,
                        size: 28,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Cash in drawer',
                            style: TextStyle(
                              fontSize: 12,
                              color: theme.colorScheme.onPrimaryContainer
                                  .withValues(alpha: 0.7),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            money(jnum(cash.first['revenue'])),
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.onPrimaryContainer,
                              fontFeatures: const [
                                FontFeature.tabularFigures()
                              ],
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
          const SectionTitle('By payment method'),
          if (methods.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: EmptyView(
                'No sales on this day.',
                icon: Icons.today_outlined,
              ),
            )
          else
            Card(
              elevation: 0,
              color: theme.colorScheme.surfaceContainerLow,
              child: ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: methods.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (_, i) {
                  final r = methods[i];
                  return ListTile(
                    title: Text(
                      me.paymentLabel('${r['payment_method']}'),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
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
      ),
    );
  }
}
