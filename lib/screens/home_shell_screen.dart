import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/app_state.dart';
import 'account_screen.dart';
import 'collections_screen.dart';
import 'customers_screen.dart';
import 'my_day_screen.dart';
import 'products_screen.dart';
import 'reports_screen.dart';
import 'sales_screen.dart';
import 'till_screen.dart';

class _Dest {
  const _Dest(this.label, this.icon, this.page, {this.usesShop = false});

  final String label;
  final IconData icon;
  final Widget page;

  /// Shows the shop picker in the app bar (for people who can pick a shop).
  final bool usesShop;
}

/// The main screen. Its menu is built from the person's `permissions`, not
/// from the role name, so new roles work without an app update.
///
/// Home screen: has `sell` -> Till; has `reports.view` -> Dashboard;
/// only `collections.view` (accountant) -> Collections.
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
        const _Dest('Till', Icons.point_of_sale, TillScreen(), usesShop: true),
      if (me.can('reports.view'))
        const _Dest('Dashboard', Icons.insights_outlined, ReportsScreen()),
      if (me.can('sales.view'))
        const _Dest('Sales', Icons.receipt_long_outlined, SalesScreen()),
      if (me.can('products.edit') || me.can('stock.edit'))
        const _Dest('Products & stock', Icons.inventory_2_outlined,
            ProductsScreen(),
            usesShop: true),
      if (me.can('collections.view'))
        const _Dest('Collections', Icons.account_balance_wallet_outlined,
            CollectionsScreen()),
      if (me.can('customers.view'))
        const _Dest('Customers', Icons.people_outline, CustomersScreen()),
      if (me.can('sell'))
        const _Dest('My day', Icons.today_outlined, MyDayScreen()),
      const _Dest('Account', Icons.account_circle_outlined, AccountScreen()),
    ];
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

        return Scaffold(
          appBar: AppBar(
            title: Text(
              d.usesShop && shop != null && !appState.canPickShop
                  ? '${d.label} · ${shop.name}'
                  : d.label,
            ),
            actions: [
              if (d.usesShop && appState.canPickShop)
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<int>(
                      value: shop?.id,
                      items: [
                        for (final s in me.shops)
                          DropdownMenuItem(value: s.id, child: Text(s.name)),
                      ],
                      onChanged: (id) {
                        if (id == null) return;
                        appState.selectShop(
                            me.shops.firstWhere((s) => s.id == id));
                      },
                    ),
                  ),
                ),
            ],
          ),
          drawer: Drawer(
            child: SafeArea(
              child: Column(
                children: [
                  UserAccountsDrawerHeader(
                    accountName: Text(me.user.name),
                    accountEmail:
                    Text('${me.business.name} · ${me.user.roleLabel}'),
                    currentAccountPicture: const CircleAvatar(
                        child: Icon(Icons.person_outline, size: 32)),
                  ),
                  Expanded(
                    child: ListView(
                      padding: EdgeInsets.zero,
                      children: [
                        for (var i = 0; i < dests.length; i++)
                          ListTile(
                            leading: Icon(dests[i].icon),
                            title: Text(dests[i].label),
                            selected: i == index,
                            onTap: () {
                              setState(() => _index = i);
                              Navigator.pop(context);
                            },
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          body: KeyedSubtree(key: ValueKey(d.label), child: d.page),
        );
      },
    );
  }
}
