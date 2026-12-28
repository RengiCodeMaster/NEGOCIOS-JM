import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:negocios_jm/core/errors/domain_exception.dart';
import 'package:negocios_jm/features/catalog/domain/product.dart';
import 'package:negocios_jm/features/catalog/presentation/catalog_providers.dart';
import 'package:negocios_jm/features/sales/domain/create_sale_use_case.dart';
import 'package:negocios_jm/features/sales/domain/sale.dart';
import 'package:negocios_jm/features/sales/presentation/sales_providers.dart';
import 'package:negocios_jm/features/sales/presentation/widgets/sale_checkout_card.dart';
import 'package:negocios_jm/features/settings/presentation/settings_providers.dart';

class NewSaleScreen extends ConsumerStatefulWidget {
  const NewSaleScreen({super.key});

  @override
  ConsumerState<NewSaleScreen> createState() => _NewSaleScreenState();
}

class _NewSaleScreenState extends ConsumerState<NewSaleScreen> {
  final Map<int, int> _quantities = {};
  final _initialPaymentController = TextEditingController(text: '0');
  final _newCustomerController = TextEditingController();
  final _noteController = TextEditingController();

  SaleType _saleType = SaleType.contado;
  PaymentMethod _paymentMethod = PaymentMethod.efectivo;
  int? _selectedCustomerId;
  bool _creatingCustomer = false;
  bool _saving = false;
  String? _formError;

  @override
  void dispose() {
    _initialPaymentController.dispose();
    _newCustomerController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _changeQty(int productId, int delta) {
    setState(() {
      _formError = null;
      final next = (_quantities[productId] ?? 0) + delta;
      if (next <= 0) {
        _quantities.remove(productId);
      } else {
        _quantities[productId] = next;
      }
    });
  }

  List<SaleItemDraft> _buildDraftItems(List<Product> products) {
    return [
      for (final product in products)
        if ((_quantities[product.id] ?? 0) > 0)
          SaleItemDraft(
            productId: product.id,
            productName: product.name,
            unitLabel: product.unitLabel,
            unitCostAtSale: product.unitCost,
            salePriceAtSale: product.salePrice,
            availableStock: product.stockQuantity,
            quantity: _quantities[product.id]!,
          ),
    ];
  }

  Future<void> _submit(
    List<Product> products,
    List<Customer> customers, {
    bool confirmStockShortage = false,
  }) async {
    setState(() => _formError = null);

    final items = _buildDraftItems(products);
    final rawInitial =
        _initialPaymentController.text.trim().replaceAll(',', '.');
    final initialPayment = _saleType == SaleType.fiado
        ? (rawInitial.isEmpty ? 0.0 : double.tryParse(rawInitial))
        : 0.0;

    if (initialPayment == null) {
      setState(() => _formError = 'Ingresa un pago inicial válido.');
      return;
    }

    final useNewCustomer = _creatingCustomer || customers.isEmpty;

    setState(() => _saving = true);
    try {
      final result = await ref.read(createSaleUseCaseProvider)(
        type: _saleType,
        paymentMethod: _paymentMethod,
        customerId: useNewCustomer ? null : _selectedCustomerId,
        newCustomerName: useNewCustomer ? _newCustomerController.text : null,
        items: items,
        initialPayment: initialPayment,
        note: _noteController.text,
        confirmStockShortage: confirmStockShortage,
      );

      if (!mounted) return;

      if (result is SaleNeedsStockConfirmation) {
        final summary = result.warnings
            .map(
              (w) =>
                  '• ${w.productName}: pides ${w.requestedQuantity} ${w.unitLabel}, quedan ${w.availableStock}.',
            )
            .join('\n');
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Stock insuficiente'),
            content: Text(
              '$summary\n\n¿Confirmar la venta igual? El stock quedará en 0.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(120, 44),
                ),
                child: const Text('Confirmar igual'),
              ),
            ],
          ),
        );
        if (confirmed == true && mounted) {
          await _submit(products, customers, confirmStockShortage: true);
        }
        return;
      }

      if (result is SaleCreated) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              result.sale.type == SaleType.fiado
                  ? 'Venta fiada registrada (#${result.sale.id}).'
                  : 'Venta registrada (#${result.sale.id}).',
            ),
          ),
        );
        Navigator.of(context).pop(result.sale);
      }
    } on DomainException catch (error) {
      if (!mounted) return;
      setState(() => _formError = error.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final productsAsync = ref.watch(activeProductsStreamProvider);
    final customers =
        ref.watch(customersStreamProvider).valueOrNull ?? const <Customer>[];
    final settings = ref.watch(businessSettingsStreamProvider).valueOrNull;
    final formatter = ref.watch(currencyFormatterProvider);
    final currencySymbol = settings?.currencySymbol ?? 'S/';

    return Scaffold(
      appBar: AppBar(title: const Text('Nueva venta')),
      body: productsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Text('No se pudieron cargar los productos: $error'),
        ),
        data: (products) {
          if (products.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Primero agrega productos en la pestaña Stock para poder vender.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          final items = _buildDraftItems(products);
          final total = items.fold<double>(0, (sum, i) => sum + i.subtotal);
          final estimatedProfit =
              items.fold<double>(0, (sum, i) => sum + i.estimatedProfit);

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
            children: [
              Text(
                'Elige productos',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 10),
              for (final product in products) ...[
                SaleProductQtyRow(
                  product: product,
                  formattedPrice: formatter.format(
                    product.salePrice,
                    symbol: currencySymbol,
                  ),
                  quantity: _quantities[product.id] ?? 0,
                  onDecrement: (_quantities[product.id] ?? 0) > 0
                      ? () => _changeQty(product.id, -1)
                      : null,
                  onIncrement: () => _changeQty(product.id, 1),
                ),
                const SizedBox(height: 8),
              ],
              const SizedBox(height: 12),
              SaleCheckoutCard(
                saleType: _saleType,
                paymentMethod: _paymentMethod,
                customers: customers,
                selectedCustomerId: _selectedCustomerId,
                creatingCustomer: _creatingCustomer,
                currencySymbol: currencySymbol,
                newCustomerController: _newCustomerController,
                initialPaymentController: _initialPaymentController,
                noteController: _noteController,
                onSaleTypeChanged: (next) => setState(() {
                  _saleType = next;
                  _formError = null;
                }),
                onPaymentMethodChanged: (next) =>
                    setState(() => _paymentMethod = next),
                onToggleCreatingCustomer: () => setState(() {
                  _creatingCustomer = !_creatingCustomer;
                  _formError = null;
                }),
                onCustomerSelected: (id) =>
                    setState(() => _selectedCustomerId = id),
              ),
              const SizedBox(height: 16),
              if (_formError != null) ...[
                Text(
                  _formError!,
                  style: const TextStyle(
                    color: Color(0xFF9B2C2C),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 10),
              ],
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Total',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          Text(
                            formatter.format(total, symbol: currencySymbol),
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Ganancia estimada',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          Text(
                            formatter.format(
                              estimatedProfit,
                              symbol: currencySymbol,
                            ),
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(
                                  color: const Color(0xFF2D6A4F),
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      FilledButton(
                        onPressed: _saving
                            ? null
                            : () => _submit(products, customers),
                        child: Text(
                          _saleType == SaleType.fiado
                              ? 'Registrar fiado'
                              : 'Confirmar venta',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
