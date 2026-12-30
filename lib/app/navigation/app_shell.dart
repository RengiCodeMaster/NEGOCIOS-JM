import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:negocios_jm/app/theme/app_tokens.dart';
import 'package:negocios_jm/features/catalog/presentation/stock_screen.dart';
import 'package:negocios_jm/features/dashboard/presentation/dashboard_screen.dart';
import 'package:negocios_jm/features/debts/presentation/debts_screen.dart';
import 'package:negocios_jm/features/finance/presentation/finance_screen.dart';
import 'package:negocios_jm/features/sales/presentation/new_sale_screen.dart';
import 'package:negocios_jm/features/settings/presentation/settings_providers.dart';
import 'package:negocios_jm/features/settings/presentation/settings_screen.dart';

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  int _selectedIndex = 0;

  static const _destinations = [
    NavigationDestination(
      icon: Icon(Icons.home_outlined),
      selectedIcon: Icon(Icons.home_rounded),
      label: 'Inicio',
    ),
    NavigationDestination(
      icon: Icon(Icons.inventory_2_outlined),
      selectedIcon: Icon(Icons.inventory_2_rounded),
      label: 'Stock',
    ),
    NavigationDestination(
      icon: Icon(Icons.account_balance_wallet_outlined),
      selectedIcon: Icon(Icons.account_balance_wallet_rounded),
      label: 'Deudas',
    ),
    NavigationDestination(
      icon: Icon(Icons.pie_chart_outline_rounded),
      selectedIcon: Icon(Icons.pie_chart_rounded),
      label: 'Finanzas',
    ),
  ];

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
    );
  }

  void _openNewSale() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const NewSaleScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settingsAsync = ref.watch(businessSettingsStreamProvider);
    final businessName = settingsAsync.valueOrNull?.businessName ?? 'Mi Negocio';

    const pages = [
      DashboardScreen(),
      StockScreen(),
      DebtsScreen(),
      FinanceScreen(),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= AppBreakpoints.wideLayout;

        return Scaffold(
          appBar: AppBar(
            title: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.asset(
                    'assets/icons/app_logo.png',
                    width: 28,
                    height: 28,
                    semanticLabel: 'Logo Negocios JM',
                  ),
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    businessName,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: 'Ajustes del negocio',
                onPressed: _openSettings,
                icon: const Icon(Icons.settings_rounded),
              ),
              const SizedBox(width: AppSpacing.xs),
            ],
          ),
          body: Row(
            children: [
              if (isWide)
                NavigationRail(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: (index) {
                    setState(() => _selectedIndex = index);
                  },
                  labelType: NavigationRailLabelType.all,
                  destinations: const [
                    NavigationRailDestination(
                      icon: Icon(Icons.home_outlined),
                      selectedIcon: Icon(Icons.home_rounded),
                      label: Text('Inicio'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.inventory_2_outlined),
                      selectedIcon: Icon(Icons.inventory_2_rounded),
                      label: Text('Stock'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.account_balance_wallet_outlined),
                      selectedIcon: Icon(Icons.account_balance_wallet_rounded),
                      label: Text('Deudas'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.pie_chart_outline_rounded),
                      selectedIcon: Icon(Icons.pie_chart_rounded),
                      label: Text('Finanzas'),
                    ),
                  ],
                ),
              if (isWide) const VerticalDivider(width: 1),
              Expanded(
                child: IndexedStack(
                  index: _selectedIndex,
                  children: pages,
                ),
              ),
            ],
          ),
          floatingActionButtonLocation: _selectedIndex == 1
              ? FloatingActionButtonLocation.startFloat
              : FloatingActionButtonLocation.endFloat,
          floatingActionButton: FloatingActionButton.extended(
            heroTag: 'nueva-venta',
            onPressed: _openNewSale,
            backgroundColor: AppColors.primary,
            foregroundColor: AppColors.onPrimary,
            icon: const Icon(Icons.point_of_sale_rounded),
            label: const Text('Vender'),
          ),
          bottomNavigationBar: isWide
              ? null
              : NavigationBar(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: (index) {
                    setState(() => _selectedIndex = index);
                  },
                  destinations: _destinations,
                ),
        );
      },
    );
  }
}
