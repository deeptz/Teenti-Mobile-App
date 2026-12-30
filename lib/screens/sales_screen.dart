import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/api_client.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/app_state.dart';
import '../widgets/common.dart';
import '../widgets/shop_picker.dart';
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
  bool _moreFailed = false;
  bool _opening = false;
  bool _loadedOnce = false;
  Timer? _debounce;

  /// Only the answer to the last question counts, also when an earlier one
  /// arrives later.
  int _request = 0;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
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
      final page = await api.sales(
        from: _from,
        to: _to,
        // Someone who belongs to a shop only asks for that shop.
        shopId: appState.me?.user.shopId ?? _shopId,
        q: _search.text.trim(),
        status: _status,
        before: more ? _next : null,
      );
      if (!mounted || request != _request) return;
      setState(() {
        _items = more ? [..._items, ...page.items] : page.items;
        // An empty page is the end, whatever the server says.
        _next = page.items.isEmpty ? null : page.nextBefore;
        _loadedOnce = true;
      });
    } on ApiException catch (e) {
      if (!mounted || request != _request) return;
      if (more) {
        // Keep the sales that are there, and offer to try again.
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
    if (!mounted || _next == null) return;
    if (_loading || _loadingMore || _moreFailed) return;
    _load(more: true);
  }

  void _searchChanged(String _) {
    setState(() {}); // shows or hides the clear button
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), _load);
  }

  Future<void> _open(SaleSummary s) async {
    if (_opening) return; // a second tap would open the receipt twice
    HapticFeedback.selectionClick();
    setState(() => _opening = true);
    try {
      final sale = await api.sale(s.id);
      if (!mounted) return;
      setState(() => _opening = false);
      final changed = await Navigator.of(context).push<bool>(
          MaterialPageRoute<bool>(builder: (_) => ReceiptScreen(sale: sale)));
      if (changed == true && mounted) _load();
    } catch (e) {
      if (mounted) toast(context, errorText(e));
    } finally {
      if (mounted && _opening) setState(() => _opening = false);
    }
  }

  /// The day in Tanzania, not in UTC: a sale at 1 am belongs to the new day.
  String _dayOf(DateTime date) {
    final now = tzNow();
    final d = toTz(date);
    final diff = DateTime.utc(now.year, now.month, now.day)
        .difference(DateTime.utc(d.year, d.month, d.day))
        .inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    return fmtDateWords(date);
  }

  @override
  Widget build(BuildContext context) {
    final me = appState.me!;
    final theme = Theme.of(context);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: TextField(
            style: theme.textTheme.bodyMedium,
            controller: _search,
            textInputAction: TextInputAction.search,
            onChanged: _searchChanged,
            onSubmitted: (_) => _load(),
            decoration: InputDecoration(
              hintText: 'Receipt no, customer, phone or TIN',
              prefixIcon: const Icon(Icons.search_rounded),
              isDense: true,
              suffixIcon: _search.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear',
                      icon: const Icon(Icons.clear_rounded),
                      onPressed: () {
                        _search.clear();
                        _load();
                      },
                    ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 8, 0),
          child: Row(
            children: [
              Expanded(
                child: ChipRow<int>(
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
              ),
              _statusFilter(theme),
            ],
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
          child: _opening || _loading && _loadedOnce
              ? const LinearProgressIndicator()
              : null,
        ),
        Expanded(child: _body(context)),
      ],
    );
  }

  /// Rarely changed, so an icon instead of a row of buttons. It is colored
  /// while some sales are left out.
  Widget _statusFilter(ThemeData theme) => PopupMenuButton<String>(
        tooltip: 'Status',
        position: PopupMenuPosition.under,
        initialValue: _status,
        icon: Icon(
          Icons.filter_list_rounded,
          color: _status.isEmpty ? null : theme.colorScheme.primary,
        ),
        onSelected: (v) {
          HapticFeedback.selectionClick();
          _status = v;
          _load();
        },
        itemBuilder: (_) => [
          for (final (value, label) in const [
            ('', 'All sales'),
            ('completed', 'Completed only'),
            ('voided', 'Voided only'),
          ])
            PopupMenuItem(
              value: value,
              child: Text(label, style: theme.textTheme.bodyMedium),
            ),
        ],
      );

  Widget _body(BuildContext context) {
    if (_error != null) return ErrorView(message: _error!, onRetry: _load);
    if (!_loadedOnce) return const Spinner();
    if (_items.isEmpty) {
      return const EmptyView(
        'No sales found for this filter.',
        icon: Icons.receipt_long_rounded,
      );
    }

    final theme = Theme.of(context);
    final days = <String, List<SaleSummary>>{};
    for (final s in _items) {
      days.putIfAbsent(_dayOf(s.createdAt), () => []).add(s);
    }

    final shape = theme.cardTheme.shape ??
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(16));

    // Slivers, so only the sales near the screen are built.
    return RefreshIndicator(
      onRefresh: _load,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          for (final MapEntry(key: day, value: sales) in days.entries) ...[
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverToBoxAdapter(
                child: _dayHeader(
                  theme,
                  day,
                  // No total for only voided sales, nor for the last day while
                  // it may go on in the sales that aren't loaded yet.
                  _status == 'voided' ||
                          _next != null && day == days.keys.last
                      ? null
                      : sales
                          .where((s) => !s.isVoided)
                          .fold<double>(0, (sum, s) => sum + s.total),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: DecoratedSliver(
                decoration: ShapeDecoration(
                  color: theme.colorScheme.surfaceContainerLow,
                  shape: shape,
                ),
                sliver: SliverList.builder(
                  itemCount: sales.length,
                  // Its own Material: the tap effect shows above the color.
                  itemBuilder: (_, i) => Material(
                    type: MaterialType.transparency,
                    child: _row(theme, sales[i]),
                  ),
                ),
              ),
            ),
          ],
          // Built only when it comes near the screen: that loads the next page.
          SliverList.builder(
            itemCount: _next == null ? 0 : 1,
            itemBuilder: (_, _) {
              WidgetsBinding.instance
                  .addPostFrameCallback((_) => _reachedEnd());
              return Padding(
                padding: const EdgeInsets.all(16),
                child: _moreFailed
                    ? OutlinedButton(
                        onPressed: () => _load(more: true),
                        child: const Text('Try again'),
                      )
                    : const Center(child: CircularProgressIndicator()),
              );
            },
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ],
      ),
    );
  }

  /// The day, with what was sold on it. Voided sales don't count.
  Widget _dayHeader(ThemeData theme, String day, double? total) => Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 8),
        child: Row(
          children: [
            Expanded(child: Text(day, style: theme.textTheme.titleMedium)),
            if (total != null)
              Text(money(total), style: theme.textTheme.titleSmall?.tabular),
          ],
        ),
      );

  Widget _row(ThemeData theme, SaleSummary s) {
    final me = appState.me!;
    final details = [
      fmtDateTime(s.createdAt).substring(11), // the day is in the header
      me.paymentLabel(s.paymentMethod),
      if ((s.customerName ?? '').isNotEmpty) s.customerName!,
      // Only while more than one shop is shown.
      if ((s.shopName ?? '').isNotEmpty &&
          me.shops.length > 1 &&
          me.user.shopId == null &&
          _shopId == null)
        titleCase(s.shopName!),
    ].join(' · ');

    return ListTile(
      title: Wrap(
        spacing: 8,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(s.receiptNo),
          if (s.isVoided) Pill('Voided', color: theme.colorScheme.error),
        ],
      ),
      subtitle: Text(details),
      // Shrinks to fit the row with large system text.
      trailing: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.4,
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            money(s.total),
            style: theme.textTheme.titleSmall?.tabular.copyWith(
              decoration: s.isVoided ? TextDecoration.lineThrough : null,
              color: s.isVoided ? theme.colorScheme.onSurfaceVariant : null,
            ),
          ),
        ),
      ),
      onTap: () => _open(s),
    );
  }
}
