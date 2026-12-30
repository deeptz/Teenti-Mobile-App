import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/format.dart';
import '../core/i18n.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/app_state.dart';
import '../widgets/common.dart';
import '../widgets/package_widgets.dart';
import 'collections_screen.dart';
import 'customers_screen.dart';
import 'products_screen.dart';
import 'profile_screen.dart';
import 'reports_screen.dart';
import 'sales_screen.dart';
import 'till_screen.dart';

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

  List<AppScreen> _screens(Me me) {
    return [
      if (me.can('sell'))
        const AppScreen('Till', Icons.point_of_sale_rounded, TillScreen(), usesShop: true),
      if (me.can('reports.view'))
        const AppScreen('Dashboard', Icons.insights_rounded, ReportsScreen()),
      if (me.can('sales.view'))
        const AppScreen('Sales', Icons.receipt_long_rounded, SalesScreen()),
      if (me.can('products.edit') || me.can('stock.edit'))
        const AppScreen('Stock', Icons.inventory_2_rounded, ProductsScreen(),
            usesShop: true),
      if (me.can('collections.view'))
        const AppScreen('Collections', Icons.account_balance_wallet_rounded,
            CollectionsScreen(),
            details: 'Mobile money balance and payments'),
      if (me.can('customers.view'))
        const AppScreen('Customers', Icons.people_rounded, CustomersScreen(),
            details: 'Contacts, purchases and total spent'),
    ];
  }

  void _openProfile(List<AppScreen> screens) {
    HapticFeedback.selectionClick();
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => ProfileScreen(screens: screens),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final me = appState.me;
        if (me == null) return const SizedBox.shrink();

        // Five tabs at most. The other screens are rows on the profile page.
        final screens = _screens(me);
        final tabs = screens.take(5).toList();
        final others = screens.skip(5).toList();
        if (tabs.isEmpty) return const ProfileScreen();
        final index = _index.clamp(0, tabs.length - 1);
        final d = tabs[index];
        final shop = appState.currentShop;

        return Scaffold(
          appBar: AppBar(
            // The till shows the logo, every other tab its own name.
            title: d.page is TillScreen
                ? const TeentiLogo()
                : Text(tr(d.label)),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: IconButton(
                  tooltip: tr('Profile'),
                  icon: CircleAvatar(
                    radius: 20,
                    backgroundColor: AppTheme.brand,
                    child: Text(
                      me.user.name.isNotEmpty
                          ? me.user.name[0].toUpperCase()
                          : 'T',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                      ),
                    ),
                  ),
                  onPressed: () => _openProfile(others),
                ),
              ),
            ],
          ),
          body: Column(
            children: [
              PackageBar(showDueSoon: d.page is ReportsScreen),
              // The shop in use, above the search box. It is changed on the
              // profile page.
              if (d.usesShop && shop != null && me.shops.length > 1)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      titleCase(shop.name),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: KeyedSubtree(
                    // The pages are const: only a new key shows them in a newly
                    // chosen language.
                    key: ValueKey((d.label, appState.language)),
                    child: d.page,
                  ),
                ),
              ),
            ],
          ),
          // Large system text grows the labels only as far as the longest one
          // ("Makusanyo", about 62 wide) still fits on one line.
          bottomNavigationBar: tabs.length < 2
              ? null // nothing to switch between
              : MediaQuery.withClampedTextScaling(
                  maxScaleFactor:
                      (MediaQuery.sizeOf(context).width / tabs.length / 64)
                          .clamp(1.0, 1.3),
                  child: NavigationBar(
                    selectedIndex: index,
                    onDestinationSelected: (i) {
                      HapticFeedback.selectionClick();
                      setState(() => _index = i);
                    },
                    destinations: [
                      for (final t in tabs)
                        NavigationDestination(
                          icon: Icon(t.icon),
                          selectedIcon: Icon(t.icon, color: AppTheme.brand),
                          label: tr(t.label),
                        ),
                    ],
                  ),
                ),
        );
      },
    );
  }
}
