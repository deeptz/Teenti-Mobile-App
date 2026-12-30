import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/i18n.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/app_state.dart';
import '../widgets/common.dart';
import '../widgets/package_widgets.dart';
import 'collections_screen.dart';
import 'customers_screen.dart';
import 'products_screen.dart';
import 'reports_screen.dart';
import 'sales_screen.dart';
import 'settings_screen.dart';
import 'till_screen.dart';

class _Dest {
  const _Dest(this.label, this.icon, this.page, {this.usesShop = false});

  final String label;
  final IconData icon;
  final Widget page;

  final bool usesShop;
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // The shop's products are needed by the till and the product list.
    WidgetsBinding.instance.addPostFrameCallback((_) => appState.loadProducts());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Settings, shops and permissions can change on the website.
    if (state == AppLifecycleState.resumed) appState.refreshMe();
  }

  List<_Dest> _destinations(Me me) {
    return [
      if (me.can('sell'))
        const _Dest('Till', Icons.point_of_sale_rounded, TillScreen(), usesShop: true),
      if (me.can('reports.view'))
        const _Dest('Dashboard', Icons.insights_rounded, ReportsScreen()),
      if (me.can('sales.view'))
        const _Dest('Sales', Icons.receipt_long_rounded, SalesScreen()),
      if (me.can('products.edit') || me.can('stock.edit'))
        const _Dest('Stock', Icons.inventory_2_rounded, ProductsScreen(),
            usesShop: true),
      if (me.can('collections.view'))
        const _Dest('Collections', Icons.account_balance_wallet_rounded,
            CollectionsScreen()),
      if (me.can('customers.view'))
        const _Dest('Customers', Icons.people_rounded, CustomersScreen()),
      const _Dest('Settings', Icons.settings_rounded, SettingsScreen()),
    ];
  }

  void _openProfileSheet(BuildContext context, Me me) {
    HapticFeedback.selectionClick();
    final u = me.user;
    final b = me.business;

    showAppBottomSheet<void>(
      context: context,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        final currentShop = appState.currentShop;

        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: AppTheme.brand,
                      child: Text(
                        u.name.isNotEmpty ? u.name[0].toUpperCase() : 'T',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 22,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            u.name,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            u.email,
                            style: TextStyle(
                              fontSize: 13,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Pill(u.roleLabel),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Card(
                  elevation: 0,
                  color: theme.colorScheme.surfaceContainerLow,
                  child: ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: Colors.transparent,
                      child: Icon(Icons.storefront_rounded, color: AppTheme.brand),
                    ),
                    title: Text(
                      b.name,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text([
                      if ((b.tin ?? '').isNotEmpty) 'TIN ${b.tin}',
                      b.vatRegistered ? 'VAT-registered' : 'Not VAT-registered',
                    ].join(' · ')),
                  ),
                ),
                const SizedBox(height: 10),
                Card(
                  elevation: 0,
                  color: theme.colorScheme.surfaceContainerLow,
                  child: Column(
                    children: [
                      for (final s in me.shops) ...[
                        ListTile(
                          leading: Icon(
                            currentShop?.id == s.id
                                ? Icons.check_circle_rounded
                                : Icons.radio_button_unchecked_rounded,
                            color: currentShop?.id == s.id
                                ? AppTheme.brand
                                : Colors.grey,
                          ),
                          title: Text(
                            s.name,
                            style: TextStyle(
                              fontWeight: currentShop?.id == s.id
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              color: currentShop?.id == s.id
                                  ? AppTheme.brand
                                  : null,
                            ),
                          ),
                          subtitle: Text(
                            (s.location ?? '').isNotEmpty
                                ? s.location!
                                : 'Shop branch',
                            style: const TextStyle(fontSize: 12),
                          ),
                          trailing: currentShop?.id == s.id
                              ? const Pill('Active Shop')
                              : null,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            appState.selectShop(s);
                            Navigator.pop(ctx);
                            toast(context, 'Tracking switched to ${s.name}');
                          },
                        ),
                        if (s != me.shops.last) const Divider(height: 1),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _openMoreSheet(List<_Dest> dests, int activeIndex) {
    showAppBottomSheet<void>(
      context: context,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: Row(
                  children: [
                    Text(
                      'More Options',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppTheme.brand,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: dests.length - 4,
                  itemBuilder: (ctx, i) {
                    final destIndex = i + 4;
                    final d = dests[destIndex];
                    final isSelected = destIndex == activeIndex;
                    return ListTile(
                      leading: Icon(
                        d.icon,
                        color: isSelected ? AppTheme.brand : Colors.grey.shade700,
                      ),
                      title: Text(
                        d.label,
                        style: TextStyle(
                          fontWeight:
                              isSelected ? FontWeight.bold : FontWeight.w500,
                          color: isSelected ? AppTheme.brand : null,
                        ),
                      ),
                      trailing: isSelected
                          ? const Icon(Icons.check_rounded, color: AppTheme.brand)
                          : const Icon(Icons.chevron_right_rounded),
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _index = destIndex);
                        Navigator.pop(ctx);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final me = appState.me;
        if (me == null) return const SizedBox.shrink();

        final dests = _destinations(me);
        final index = _index.clamp(0, dests.length - 1);
        final d = dests[index];
        final shop = appState.currentShop;
        final hasMoreTab = dests.length > 5;
        final visibleDests = hasMoreTab ? dests.sublist(0, 4) : dests;
        final navBarIndex = (hasMoreTab && index >= 4) ? 4 : index;

        return Scaffold(
          appBar: AppBar(
            // The till shows the logo, every other tab its own name.
            title: d.page is TillScreen
                ? const TeentiLogo()
                : Text(
                    d.usesShop && shop != null && !appState.canPickShop
                        ? '${tr(d.label)} · ${shop.name}'
                        : tr(d.label),
                  ),
            actions: [
              if (d.usesShop && appState.canPickShop)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: AppTheme.brand.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppTheme.brand.withValues(alpha: 0.3),
                      ),
                    ),
                    // Long shop names are cut short, never the logo.
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.sizeOf(context).width - 200,
                    ),
                    child: IntrinsicWidth(
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<int>(
                          value: shop?.id,
                          isExpanded: true,
                          style: Theme.of(context)
                              .textTheme
                              .labelLarge
                              ?.copyWith(color: AppTheme.brand),
                          icon: const Icon(
                            Icons.arrow_drop_down_rounded,
                            color: AppTheme.brand,
                          ),
                          selectedItemBuilder: (_) => [
                            for (final s in me.shops)
                              Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: Text(
                                  s.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                          items: [
                            for (final s in me.shops)
                              DropdownMenuItem(
                                value: s.id,
                                child: Text(s.name, maxLines: 2),
                              ),
                          ],
                          onChanged: (id) {
                            if (id == null) return;
                            HapticFeedback.selectionClick();
                            appState.selectShop(
                                me.shops.firstWhere((s) => s.id == id));
                          },
                        ),
                      ),
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: IconButton(
                  tooltip: 'Profile & Shops',
                  icon: CircleAvatar(
                    radius: 16,
                    backgroundColor: AppTheme.brand,
                    child: Text(
                      me.user.name.isNotEmpty
                          ? me.user.name[0].toUpperCase()
                          : 'T',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  onPressed: () => _openProfileSheet(context, me),
                ),
              ),
            ],
          ),
          body: Column(
            children: [
              PackageBar(
                showDueSoon: d.page is ReportsScreen || d.page is SettingsScreen,
              ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: KeyedSubtree(
                    key: ValueKey(d.label),
                    child: d.page,
                  ),
                ),
              ),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: navBarIndex,
            onDestinationSelected: (i) {
              HapticFeedback.selectionClick();
              if (hasMoreTab && i == 4) {
                _openMoreSheet(dests, index);
              } else {
                setState(() => _index = i);
              }
            },
            destinations: [
              for (final t in visibleDests)
                NavigationDestination(
                  icon: Icon(t.icon),
                  selectedIcon: Icon(t.icon, color: AppTheme.brand),
                  label: tr(t.label),
                ),
              if (hasMoreTab)
                NavigationDestination(
                  icon: Icon(
                    index >= 4
                        ? dests[index].icon
                        : Icons.more_horiz_rounded,
                  ),
                  selectedIcon: Icon(
                    index >= 4
                        ? dests[index].icon
                        : Icons.more_horiz_rounded,
                    color: AppTheme.brand,
                  ),
                  label: index >= 4 ? tr(dests[index].label) : tr('More'),
                ),
            ],
          ),
        );
      },
    );
  }
}
