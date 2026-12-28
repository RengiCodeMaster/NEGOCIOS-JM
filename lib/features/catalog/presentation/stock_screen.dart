import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:negocios_jm/core/errors/domain_exception.dart';
import 'package:negocios_jm/core/widgets/stock_level_meter.dart';
import 'package:negocios_jm/features/catalog/domain/category.dart';
import 'package:negocios_jm/features/catalog/domain/product.dart';
import 'package:negocios_jm/features/catalog/domain/stock_movement.dart';
import 'package:negocios_jm/features/catalog/presentation/catalog_providers.dart';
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

  Future<void> _openCategoryDialog() async {
    final controller = TextEditingController();
    String? errorText;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Nueva categoría'),
              content: TextField(
                controller: controller,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: 'Nombre',
                  hintText: 'Ej. Chupetes, Gelatinas',
                  errorText: errorText,
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Cancelar'),
                ),
                FilledButton(
                  onPressed: () async {
                    try {
                      await ref.read(saveCategoryUseCaseProvider)(
                        name: controller.text,
                      );
                      if (dialogContext.mounted) {
                        Navigator.of(dialogContext).pop();
                      }
                    } on DomainException catch (error) {
                      setDialogState(() => errorText = error.message);
                    }
                  },
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(110, 44),
                  ),
                  child: const Text('Guardar'),
                ),
              ],
            );
          },
        );
      },
    );
    controller.dispose();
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
      builder: (_) => _ProductFormSheet(
        existing: existing,
        categories: categories,
        currencySymbol: currencySymbol,
      ),
    );
  }

  Future<void> _openAdjustStockDialog(Product product) async {
    final qtyController = TextEditingController();
    final reasonController = TextEditingController();
    StockMovementType type = StockMovementType.entrada;
    String? qtyError;
    String? reasonError;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text('Stock · ${product.name}'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Actual: ${product.stockQuantity} ${product.unitLabel}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 12),
                    SegmentedButton<StockMovementType>(
                      segments: const [
                        ButtonSegment(
                          value: StockMovementType.entrada,
                          label: Text('Entrada'),
                        ),
                        ButtonSegment(
                          value: StockMovementType.merma,
                          label: Text('Merma'),
                        ),
                        ButtonSegment(
                          value: StockMovementType.ajuste,
                          label: Text('Ajuste'),
                        ),
                      ],
                      selected: {type},
                      onSelectionChanged: (selection) {
                        setDialogState(() {
                          type = selection.first;
                          qtyError = null;
                        });
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: qtyController,
                      keyboardType:
                          const TextInputType.numberWithOptions(signed: true),
                      decoration: InputDecoration(
                        labelText: type == StockMovementType.ajuste
                            ? 'Cantidad (+ o -)'
                            : 'Cantidad',
                        hintText: type == StockMovementType.ajuste
                            ? 'Ej. 5 o -2'
                            : 'Ej. 10',
                        errorText: qtyError,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: reasonController,
                      decoration: InputDecoration(
                        labelText: 'Motivo (opcional)',
                        hintText: type == StockMovementType.merma
                            ? 'Ej. Se derritió / dañado'
                            : 'Ej. Producción del día',
                        errorText: reasonError,
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Cancelar'),
                ),
                FilledButton(
                  onPressed: () async {
                    final parsed = int.tryParse(qtyController.text.trim());
                    if (parsed == null) {
                      setDialogState(() {
                        qtyError = 'Ingresa un número entero válido.';
                      });
                      return;
                    }
                    try {
                      await ref.read(adjustStockUseCaseProvider)(
                        productId: product.id,
                        type: type,
                        quantity: parsed,
                        reason: reasonController.text,
                      );
                      if (dialogContext.mounted) {
                        Navigator.of(dialogContext).pop();
                      }
                    } on DomainException catch (error) {
                      setDialogState(() {
                        if (error.field == 'reason') {
                          reasonError = error.message;
                        } else {
                          qtyError = error.message;
                        }
                      });
                    }
                  },
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(110, 44),
                  ),
                  child: const Text('Aplicar'),
                ),
              ],
            );
          },
        );
      },
    );
    qtyController.dispose();
    reasonController.dispose();
  }

  Future<void> _confirmArchive(Product product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Archivar producto'),
        content: Text(
          '¿Archivar "${product.name}"? Dejará de salir en tu lista, pero su historial se conserva.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              minimumSize: const Size(110, 44),
            ),
            child: const Text('Archivar'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(archiveProductUseCaseProvider)(product.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settingsAsync = ref.watch(businessSettingsStreamProvider);
    final categoriesAsync = ref.watch(categoriesStreamProvider);
    final productsAsync = ref.watch(activeProductsStreamProvider);
    final formatter = ref.watch(currencyFormatterProvider);

    final settings = settingsAsync.valueOrNull;
    final currencySymbol = settings?.currencySymbol ?? 'S/';
    final defaultThreshold = settings?.defaultLowStockThreshold ?? 5;
    final categories = categoriesAsync.valueOrNull ?? const <Category>[];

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
            if (_onlyLowStock && !p.isLowStock(defaultThreshold)) {
              return false;
            }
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
                onChanged: (value) {
                  setState(() => _searchQuery = value.trim().toLowerCase());
                },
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
                      onPressed: _openCategoryDialog,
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
                  _ProductCard(
                    product: product,
                    currencySymbol: currencySymbol,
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
                    onAdjust: () => _openAdjustStockDialog(product),
                    onEdit: () => _openProductSheet(
                      existing: product,
                      categories: categories,
                      currencySymbol: currencySymbol,
                    ),
                    onArchive: () => _confirmArchive(product),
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

class _ProductCard extends StatelessWidget {
  const _ProductCard({
    required this.product,
    required this.currencySymbol,
    required this.defaultThreshold,
    required this.formattedSale,
    required this.formattedCost,
    required this.formattedProfit,
    required this.onAdjust,
    required this.onEdit,
    required this.onArchive,
  });

  final Product product;
  final String currencySymbol;
  final int defaultThreshold;
  final String formattedSale;
  final String formattedCost;
  final String formattedProfit;
  final VoidCallback onAdjust;
  final VoidCallback onEdit;
  final VoidCallback onArchive;

  @override
  Widget build(BuildContext context) {
    final threshold = product.effectiveThreshold(defaultThreshold);
    final out = product.isOutOfStock();
    final low = product.isLowStock(defaultThreshold);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Venta $formattedSale · Costo $formattedCost',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Más opciones',
                  onSelected: (value) {
                    if (value == 'edit') onEdit();
                    if (value == 'archive') onArchive();
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('Editar')),
                    PopupMenuItem(value: 'archive', child: Text('Archivar')),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  out
                      ? 'Agotado (0 ${product.unitLabel})'
                      : '${product.stockQuantity} ${product.unitLabel}${low ? ' · Stock bajo' : ''}',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
                Text(
                  'Ganas $formattedProfit / ${product.unitLabel}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: const Color(0xFF2D6A4F),
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            StockLevelMeter(
              quantity: product.stockQuantity,
              lowStockThreshold: threshold,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onAdjust,
                    icon: const Icon(Icons.swap_vert_rounded, size: 18),
                    label: const Text('Mover stock'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductFormSheet extends ConsumerStatefulWidget {
  const _ProductFormSheet({
    required this.existing,
    required this.categories,
    required this.currencySymbol,
  });

  final Product? existing;
  final List<Category> categories;
  final String currencySymbol;

  @override
  ConsumerState<_ProductFormSheet> createState() => _ProductFormSheetState();
}

class _ProductFormSheetState extends ConsumerState<_ProductFormSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _costController;
  late final TextEditingController _priceController;
  late final TextEditingController _unitController;
  late final TextEditingController _stockController;
  late final TextEditingController _thresholdController;
  int? _categoryId;
  bool _saving = false;

  String? _nameError;
  String? _costError;
  String? _priceError;
  String? _unitError;
  String? _stockError;
  String? _thresholdError;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameController = TextEditingController(text: e?.name ?? '');
    _costController =
        TextEditingController(text: e != null ? e.unitCost.toString() : '');
    _priceController =
        TextEditingController(text: e != null ? e.salePrice.toString() : '');
    _unitController = TextEditingController(text: e?.unitLabel ?? 'u.');
    _stockController =
        TextEditingController(text: e != null ? e.stockQuantity.toString() : '0');
    _thresholdController = TextEditingController(
      text: e?.lowStockThreshold?.toString() ?? '',
    );
    _categoryId = e?.categoryId;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _costController.dispose();
    _priceController.dispose();
    _unitController.dispose();
    _stockController.dispose();
    _thresholdController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _nameError = null;
      _costError = null;
      _priceError = null;
      _unitError = null;
      _stockError = null;
      _thresholdError = null;
    });

    final cost = double.tryParse(_costController.text.trim().replaceAll(',', '.'));
    final price = double.tryParse(_priceController.text.trim().replaceAll(',', '.'));
    final stock = int.tryParse(_stockController.text.trim());
    final thresholdText = _thresholdController.text.trim();
    final threshold = thresholdText.isEmpty ? null : int.tryParse(thresholdText);

    if (cost == null) {
      setState(() => _costError = 'Ingresa un costo válido (ej. 0.50).');
      return;
    }
    if (price == null) {
      setState(() => _priceError = 'Ingresa un precio de venta válido.');
      return;
    }
    if (stock == null) {
      setState(() => _stockError = 'Ingresa un stock entero válido.');
      return;
    }
    if (thresholdText.isNotEmpty && threshold == null) {
      setState(() => _thresholdError = 'Ingresa un número entero o déjalo vacío.');
      return;
    }

    setState(() => _saving = true);
    try {
      await ref.read(saveProductUseCaseProvider)(
        id: widget.existing?.id,
        categoryId: _categoryId,
        name: _nameController.text,
        unitCost: cost,
        salePrice: price,
        unitLabel: _unitController.text,
        stockQuantity: stock,
        lowStockThreshold: threshold,
      );
      if (mounted) Navigator.of(context).pop();
    } on DomainException catch (error) {
      if (!mounted) return;
      setState(() {
        switch (error.field) {
          case 'name':
            _nameError = error.message;
          case 'unitCost':
            _costError = error.message;
          case 'salePrice':
            _priceError = error.message;
          case 'unitLabel':
            _unitError = error.message;
          case 'stockQuantity':
            _stockError = error.message;
          case 'lowStockThreshold':
            _thresholdError = error.message;
        }
      });
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.existing == null ? 'Nuevo producto' : 'Editar producto',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _nameController,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: 'Nombre del producto',
                hintText: 'Ej. Chupete de fresa',
                errorText: _nameError,
              ),
            ),
            const SizedBox(height: 12),
            if (widget.categories.isNotEmpty) ...[
              DropdownButtonFormField<int?>(
                initialValue: _categoryId,
                decoration: const InputDecoration(labelText: 'Categoría'),
                items: [
                  const DropdownMenuItem<int?>(
                    value: null,
                    child: Text('Sin categoría'),
                  ),
                  for (final c in widget.categories)
                    DropdownMenuItem<int?>(value: c.id, child: Text(c.name)),
                ],
                onChanged: (value) => setState(() => _categoryId = value),
              ),
              const SizedBox(height: 12),
            ],
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _costController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: 'Costo (${widget.currencySymbol})',
                      hintText: '0.50',
                      errorText: _costError,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _priceController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: 'Venta (${widget.currencySymbol})',
                      hintText: '1.50',
                      errorText: _priceError,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _stockController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: widget.existing == null
                          ? 'Stock inicial'
                          : 'Stock actual',
                      errorText: _stockError,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _unitController,
                    decoration: InputDecoration(
                      labelText: 'Unidad',
                      hintText: 'u., vaso, paq.',
                      errorText: _unitError,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _thresholdController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Alerta de stock bajo (opcional)',
                hintText: 'Usa el valor de Ajustes si lo dejas vacío',
                errorText: _thresholdError,
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _saving ? null : _submit,
              child: Text(widget.existing == null ? 'Guardar producto' : 'Actualizar'),
            ),
          ],
        ),
      ),
    );
  }
}
