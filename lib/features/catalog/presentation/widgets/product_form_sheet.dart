import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:negocios_jm/core/errors/domain_exception.dart';
import 'package:negocios_jm/features/catalog/domain/category.dart';
import 'package:negocios_jm/features/catalog/domain/product.dart';
import 'package:negocios_jm/features/catalog/presentation/catalog_providers.dart';
import 'package:negocios_jm/features/catalog/presentation/widgets/stock_dialogs.dart';

class ProductFormSheet extends ConsumerStatefulWidget {
  const ProductFormSheet({
    super.key,
    required this.existing,
    required this.categories,
    required this.currencySymbol,
  });

  final Product? existing;
  final List<Category> categories;
  final String currencySymbol;

  @override
  ConsumerState<ProductFormSheet> createState() => _ProductFormSheetState();
}

class _ProductFormSheetState extends ConsumerState<ProductFormSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _costController;
  late final TextEditingController _priceController;
  late final TextEditingController _unitController;
  late final TextEditingController _stockController;
  late final TextEditingController _thresholdController;
  late final List<Category> _categories;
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
    _stockController = TextEditingController(
      text: e != null ? e.stockQuantity.toString() : '0',
    );
    _thresholdController = TextEditingController(
      text: e?.lowStockThreshold?.toString() ?? '',
    );
    _categoryId = e?.categoryId;
    _categories = [...widget.categories];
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

    final cost =
        double.tryParse(_costController.text.trim().replaceAll(',', '.'));
    final price =
        double.tryParse(_priceController.text.trim().replaceAll(',', '.'));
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
      setState(
        () => _thresholdError = 'Ingresa un número entero o déjalo vacío.',
      );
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
            if (_categories.isNotEmpty) ...[
              DropdownButtonFormField<int?>(
                key: ValueKey(_categoryId),
                initialValue: _categoryId,
                decoration: const InputDecoration(labelText: 'Categoría'),
                items: [
                  const DropdownMenuItem<int?>(
                    value: null,
                    child: Text('Sin categoría'),
                  ),
                  for (final c in _categories)
                    DropdownMenuItem<int?>(value: c.id, child: Text(c.name)),
                ],
                onChanged: (value) => setState(() => _categoryId = value),
              ),
              const SizedBox(height: 12),
            ],
            TextButton.icon(
              onPressed: _saving ? null : () async {
                final category = await showCategoryDialog(context, ref);
                if (category == null || !mounted) return;
                setState(() {
                  _categories.add(category);
                  _categoryId = category.id;
                });
              },
              icon: const Icon(Icons.add_rounded),
              label: const Text('Nueva categoría'),
            ),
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
              child: Text(
                widget.existing == null ? 'Guardar producto' : 'Actualizar',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
