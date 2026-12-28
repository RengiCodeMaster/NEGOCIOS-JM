import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:negocios_jm/app/theme/app_tokens.dart';
import 'package:negocios_jm/features/catalog/presentation/stock_screen.dart';
import 'package:negocios_jm/features/dashboard/presentation/dashboard_placeholder_screen.dart';
import 'package:negocios_jm/features/debts/presentation/debts_placeholder_screen.dart';
import 'package:negocios_jm/features/finance/presentation/finance_placeholder_screen.dart';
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
      DashboardPlaceholderScreen(),
      StockScreen(),
      DebtsPlaceholderScreen(),
      FinancePlaceholderScreen(),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= AppBreakpoints.wideLayout;

        return Scaffold(
          appBar: AppBar(
            title: Text(businessName),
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
          floatingActionButton: _selectedIndex == 1
              ? null
              : FloatingActionButton.extended(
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
