import 'package:flutter/material.dart';
import 'package:negocios_jm/features/catalog/domain/product.dart';
import 'package:negocios_jm/features/sales/domain/sale.dart';

class SaleProductQtyRow extends StatelessWidget {
  const SaleProductQtyRow({
    super.key,
    required this.product,
    required this.formattedPrice,
    required this.quantity,
    required this.onDecrement,
    required this.onIncrement,
  });

  final Product product;
  final String formattedPrice;
  final int quantity;
  final VoidCallback? onDecrement;
  final VoidCallback onIncrement;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    '$formattedPrice · Stock: ${product.stockQuantity} ${product.unitLabel}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Quitar ${product.name}',
              onPressed: onDecrement,
              icon: const Icon(Icons.remove_circle_outline_rounded),
            ),
            SizedBox(
              width: 28,
              child: Text(
                '$quantity',
                textAlign: TextAlign.center,
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            IconButton(
              tooltip: 'Agregar ${product.name}',
              onPressed: onIncrement,
              icon: const Icon(Icons.add_circle_rounded),
            ),
          ],
        ),
      ),
    );
  }
}

class SaleCheckoutCard extends StatelessWidget {
  const SaleCheckoutCard({
    super.key,
    required this.saleType,
    required this.paymentMethod,
    required this.customers,
    required this.selectedCustomerId,
    required this.creatingCustomer,
    required this.currencySymbol,
    required this.newCustomerController,
    required this.initialPaymentController,
    required this.noteController,
    required this.onSaleTypeChanged,
    required this.onPaymentMethodChanged,
    required this.onToggleCreatingCustomer,
    required this.onCustomerSelected,
  });

  final SaleType saleType;
  final PaymentMethod paymentMethod;
  final List<Customer> customers;
  final int? selectedCustomerId;
  final bool creatingCustomer;
  final String currencySymbol;
  final TextEditingController newCustomerController;
  final TextEditingController initialPaymentController;
  final TextEditingController noteController;
  final ValueChanged<SaleType> onSaleTypeChanged;
  final ValueChanged<PaymentMethod> onPaymentMethodChanged;
  final VoidCallback onToggleCreatingCustomer;
  final ValueChanged<int?> onCustomerSelected;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SegmentedButton<SaleType>(
              segments: const [
                ButtonSegment(
                  value: SaleType.contado,
                  label: Text('Contado'),
                ),
                ButtonSegment(
                  value: SaleType.fiado,
                  label: Text('Fiado'),
                ),
              ],
              selected: {saleType},
              onSelectionChanged: (s) => onSaleTypeChanged(s.first),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                for (final method in PaymentMethod.values)
                  ChoiceChip(
                    label: Text(method.label),
                    selected: paymentMethod == method,
                    onSelected: (_) => onPaymentMethodChanged(method),
                  ),
              ],
            ),
            if (saleType == SaleType.fiado) ...[
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Cliente',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  TextButton(
                    onPressed: onToggleCreatingCustomer,
                    child: Text(
                      creatingCustomer ? 'Elegir existente' : '+ Nuevo cliente',
                    ),
                  ),
                ],
              ),
              if (creatingCustomer || customers.isEmpty)
                TextField(
                  controller: newCustomerController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Nombre del cliente',
                    hintText: 'Ej. Carlos Pérez',
                  ),
                )
              else
                DropdownButtonFormField<int?>(
                  initialValue: selectedCustomerId,
                  decoration: const InputDecoration(labelText: 'Selecciona'),
                  items: [
                    for (final c in customers)
                      DropdownMenuItem<int?>(
                        value: c.id,
                        child: Text(c.name),
                      ),
                  ],
                  onChanged: onCustomerSelected,
                ),
              const SizedBox(height: 12),
              TextField(
                controller: initialPaymentController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Pago inicial ($currencySymbol)',
                  helperText: 'Déjalo en 0 si todo queda fiado.',
                ),
              ),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: noteController,
              decoration: const InputDecoration(
                labelText: 'Nota (opcional)',
                hintText: 'Ej. Entregado en puerta',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
