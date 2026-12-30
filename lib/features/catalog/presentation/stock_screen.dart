import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:negocios_jm/features/catalog/domain/category.dart';
import 'package:negocios_jm/features/catalog/domain/product.dart';
import 'package:negocios_jm/features/catalog/presentation/catalog_providers.dart';
import 'package:negocios_jm/features/catalog/presentation/widgets/product_card.dart';
import 'package:negocios_jm/features/catalog/presentation/widgets/product_form_sheet.dart';
import 'package:negocios_jm/features/catalog/presentation/widgets/stock_dialogs.dart';
import 'package:negocios_jm/features/settings/presentation/settings_providers.dart';

class StockScreen extends ConsumerStatefulWidget {
  const StockScreen({super.key});

  @override
  ConsumerState<StockScreen> createState() => _StockScreenState();
}

class _StockScreenState extends ConsumerState<StockScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  bool _onlyLowStock = false;
  int? _selectedCategoryId;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openProductSheet({
    Product? existing,
    required List<Category> categories,
    required String currencySymbol,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => ProductFormSheet(
        existing: existing,
        categories: categories,
        currencySymbol: currencySymbol,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(businessSettingsStreamProvider).valueOrNull;
    final categories =
        ref.watch(categoriesStreamProvider).valueOrNull ?? const <Category>[];
    final productsAsync = ref.watch(activeProductsStreamProvider);
    final formatter = ref.watch(currencyFormatterProvider);

    final currencySymbol = settings?.currencySymbol ?? 'S/';
    final defaultThreshold = settings?.defaultLowStockThreshold ?? 5;

    return Scaffold(
      body: productsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('No se pudo cargar el stock: $error'),
          ),
        ),
        data: (products) {
          final filtered = products.where((p) {
            if (_onlyLowStock && !p.isLowStock(defaultThreshold)) return false;
            if (_selectedCategoryId != null &&
                p.categoryId != _selectedCategoryId) {
              return false;
            }
            if (_searchQuery.isNotEmpty &&
                !p.name.toLowerCase().contains(_searchQuery)) {
              return false;
            }
            return true;
          }).toList();

          final lowCount =
              products.where((p) => p.isLowStock(defaultThreshold)).length;

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
            children: [
              TextField(
                controller: _searchController,
                onChanged: (v) =>
                    setState(() => _searchQuery = v.trim().toLowerCase()),
                decoration: InputDecoration(
                  hintText: 'Buscar chupetes, gelatinas...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _searchQuery.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Limpiar búsqueda',
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                          icon: const Icon(Icons.close_rounded),
                        ),
                ),
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    FilterChip(
                      label: Text('Todos (${products.length})'),
                      selected: !_onlyLowStock && _selectedCategoryId == null,
                      onSelected: (_) => setState(() {
                        _onlyLowStock = false;
                        _selectedCategoryId = null;
                      }),
                    ),
                    const SizedBox(width: 8),
                    FilterChip(
                      label: Text('Stock bajo ($lowCount)'),
                      selected: _onlyLowStock,
                      onSelected: (selected) => setState(() {
                        _onlyLowStock = selected;
                        if (selected) _selectedCategoryId = null;
                      }),
                    ),
                    for (final category in categories) ...[
                      const SizedBox(width: 8),
                      FilterChip(
                        label: Text(category.name),
                        selected: _selectedCategoryId == category.id,
                        onSelected: (selected) => setState(() {
                          _selectedCategoryId = selected ? category.id : null;
                          if (selected) _onlyLowStock = false;
                        }),
                      ),
                    ],
                    const SizedBox(width: 8),
                    ActionChip(
                      avatar: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Categoría'),
                      onPressed: () => showCategoryDialog(context, ref),
                    ),
                    for (final category in categories)
                      if (category.id == _selectedCategoryId)
                        ActionChip(
                          avatar: const Icon(Icons.edit_outlined, size: 18),
                          label: const Text('Editar categoría'),
                          onPressed: () => showCategoryDialog(
                            context,
                            ref,
                            existing: category,
                          ),
                        ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (filtered.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        const Icon(Icons.inventory_2_outlined, size: 40),
                        const SizedBox(height: 12),
                        Text(
                          products.isEmpty
                              ? 'Aún no tienes productos registrados.'
                              : 'No hay productos con ese filtro.',
                          style: Theme.of(context).textTheme.bodyMedium,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                )
              else
                for (final product in filtered) ...[
                  ProductCard(
                    product: product,
                    defaultThreshold: defaultThreshold,
                    formattedSale: formatter.format(
                      product.salePrice,
                      symbol: currencySymbol,
                    ),
                    formattedCost: formatter.format(
                      product.unitCost,
                      symbol: currencySymbol,
                    ),
                    formattedProfit: formatter.format(
                      product.unitProfit,
                      symbol: currencySymbol,
                    ),
                    onAdjust: () =>
                        showAdjustStockDialog(context, ref, product),
                    onEdit: () => _openProductSheet(
                      existing: product,
                      categories: categories,
                      currencySymbol: currencySymbol,
                    ),
                    onArchive: () =>
                        confirmArchiveProduct(context, ref, product),
                  ),
                  const SizedBox(height: 12),
                ],
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openProductSheet(
          categories: categories,
          currencySymbol: currencySymbol,
        ),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Producto'),
      ),
    );
  }
}
