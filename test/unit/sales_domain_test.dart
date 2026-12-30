import 'package:flutter_test/flutter_test.dart';
import 'package:negocios_jm/core/errors/domain_exception.dart';
import 'package:negocios_jm/features/sales/domain/create_sale_use_case.dart';
import 'package:negocios_jm/features/sales/domain/sale.dart';
import 'package:negocios_jm/features/sales/domain/sales_repository.dart';

class _FakeSalesRepository implements SalesRepository {
  final List<Sale> sales = [];
  int _nextId = 1;

  @override
  Future<Sale> createSale(ValidatedSaleDraft draft) async {
    final sale = Sale(
      id: _nextId++,
      type: draft.type,
      paymentMethod: draft.paymentMethod,
      customerId: draft.customerId ?? 99,
      totalAmount: draft.totalAmount,
      paidAmount: draft.paidAmount,
      debtAmount: draft.debtAmount,
      note: draft.note,
      createdAt: draft.createdAt,
      items: draft.items
          .map(
            (i) => SaleItem(
              id: _nextId++,
              saleId: 1,
              productId: i.productId,
              productName: i.productName,
              unitLabel: i.unitLabel,
              unitCostAtSale: i.unitCostAtSale,
              salePriceAtSale: i.salePriceAtSale,
              quantity: i.quantity,
              subtotal: i.subtotal,
            ),
          )
          .toList(),
    );
    sales.add(sale);
    return sale;
  }

  @override
  Future<List<Customer>> getCustomers() async => const [];

  @override
  Future<List<Sale>> getRecentSales({int limit = 20}) async => List.of(sales);

  @override
  Future<Sale?> getSaleById(int saleId) async =>
      sales.where((s) => s.id == saleId).firstOrNull;

  @override
  Stream<List<Customer>> watchCustomers() => Stream.value(const []);
}

SaleItemDraft _item({
  int productId = 1,
  String name = 'Chupete fresa',
  double cost = 0.5,
  double price = 1.5,
  int stock = 10,
  int qty = 2,
}) {
  return SaleItemDraft(
    productId: productId,
    productName: name,
    unitLabel: 'u.',
    unitCostAtSale: cost,
    salePriceAtSale: price,
    availableStock: stock,
    quantity: qty,
  );
}

void main() {
  group('Ventas dominio (pruebas positivas y negativas)', () {
    test('crea venta al contado con deuda 0 y total exacto', () async {
      final repo = _FakeSalesRepository();
      final useCase = CreateSaleUseCase(repo);

      final result = await useCase(
        type: SaleType.contado,
        paymentMethod: PaymentMethod.efectivo,
        items: [
          _item(productId: 1, price: 1.5, qty: 2),
          _item(productId: 2, name: 'Gelatina', cost: 0.8, price: 2.0, qty: 1),
        ],
      );

      expect(result, isA<SaleCreated>());
      final sale = (result as SaleCreated).sale;
      expect(sale.type, SaleType.contado);
      expect(sale.totalAmount, 5.0);
      expect(sale.paidAmount, 5.0);
      expect(sale.debtAmount, 0.0);
    });

    test('crea venta fiada con pago inicial parcial', () async {
      final repo = _FakeSalesRepository();
      final useCase = CreateSaleUseCase(repo);

      final result = await useCase(
        type: SaleType.fiado,
        paymentMethod: PaymentMethod.yapePlin,
        newCustomerName: 'Carlos',
        initialPayment: 4.0,
        items: [_item(price: 2.0, qty: 5)],
      );

      expect(result, isA<SaleCreated>());
      final sale = (result as SaleCreated).sale;
      expect(sale.type, SaleType.fiado);
      expect(sale.totalAmount, 10.0);
      expect(sale.paidAmount, 4.0);
      expect(sale.debtAmount, 6.0);
    });

    test('si pago inicial cubre 100%, guarda como contado (deuda 0)', () async {
      final repo = _FakeSalesRepository();
      final useCase = CreateSaleUseCase(repo);

      final result = await useCase(
        type: SaleType.fiado,
        paymentMethod: PaymentMethod.efectivo,
        newCustomerName: 'Ana',
        initialPayment: 10.0,
        items: [_item(price: 2.0, qty: 5)],
      );

      final sale = (result as SaleCreated).sale;
      expect(sale.type, SaleType.contado);
      expect(sale.debtAmount, 0.0);
    });

    test('clasifica la venta según el pago que se guarda en centavos', () {
      final fullyPaid = ValidatedSaleDraft.validate(
        requestedType: SaleType.fiado,
        paymentMethod: PaymentMethod.efectivo,
        customerId: 1,
        initialPayment: 9.999,
        items: [_item(price: 2.0, qty: 5)],
      );
      expect(fullyPaid.type, SaleType.contado);
      expect(fullyPaid.paidAmount, 10);
      expect(fullyPaid.debtAmount, 0);

      final partial = ValidatedSaleDraft.validate(
        requestedType: SaleType.fiado,
        paymentMethod: PaymentMethod.efectivo,
        customerId: 1,
        initialPayment: 9.99,
        items: [_item(price: 2.0, qty: 5)],
      );
      expect(partial.type, SaleType.fiado);
      expect(partial.debtAmount, 0.01);
      expect(
        () => ValidatedSaleDraft.validate(
          requestedType: SaleType.fiado,
          paymentMethod: PaymentMethod.efectivo,
          customerId: 1,
          initialPayment: 10.00005,
          items: [_item(price: 2.0, qty: 5)],
        ),
        throwsA(
          isA<DomainException>().having((e) => e.field, 'field', 'initialPayment'),
        ),
      );
    });

    test('pide confirmación si la cantidad supera el stock disponible', () async {
      final repo = _FakeSalesRepository();
      final useCase = CreateSaleUseCase(repo);

      final result = await useCase(
        type: SaleType.contado,
        paymentMethod: PaymentMethod.efectivo,
        items: [_item(stock: 2, qty: 5)],
      );

      expect(result, isA<SaleNeedsStockConfirmation>());
      expect(repo.sales, isEmpty);

      final confirmed = await useCase(
        type: SaleType.contado,
        paymentMethod: PaymentMethod.efectivo,
        items: [_item(stock: 2, qty: 5)],
        confirmStockShortage: true,
      );
      expect(confirmed, isA<SaleCreated>());
      expect(repo.sales, hasLength(1));
    });

    test('rechaza carrito vacío', () {
      expect(
        () => ValidatedSaleDraft.validate(
          requestedType: SaleType.contado,
          paymentMethod: PaymentMethod.efectivo,
          items: const [],
        ),
        throwsA(isA<DomainException>().having((e) => e.field, 'field', 'items')),
      );
    });

    test('rechaza cantidad <= 0', () {
      expect(
        () => ValidatedSaleDraft.validate(
          requestedType: SaleType.contado,
          paymentMethod: PaymentMethod.efectivo,
          items: [_item(qty: 0)],
        ),
        throwsA(
          isA<DomainException>().having((e) => e.field, 'field', 'quantity'),
        ),
      );
    });

    test('rechaza fiado sin cliente', () {
      expect(
        () => ValidatedSaleDraft.validate(
          requestedType: SaleType.fiado,
          paymentMethod: PaymentMethod.efectivo,
          items: [_item()],
        ),
        throwsA(
          isA<DomainException>().having((e) => e.field, 'field', 'customer'),
        ),
      );
    });

    test('rechaza pago inicial negativo o mayor al total', () {
      expect(
        () => ValidatedSaleDraft.validate(
          requestedType: SaleType.fiado,
          paymentMethod: PaymentMethod.efectivo,
          newCustomerName: 'Carlos',
          initialPayment: -1,
          items: [_item(price: 5.0, qty: 1)],
        ),
        throwsA(
          isA<DomainException>()
              .having((e) => e.field, 'field', 'initialPayment'),
        ),
      );
      expect(
        () => ValidatedSaleDraft.validate(
          requestedType: SaleType.fiado,
          paymentMethod: PaymentMethod.efectivo,
          newCustomerName: 'Carlos',
          initialPayment: 10,
          items: [_item(price: 5.0, qty: 1)],
        ),
        throwsA(
          isA<DomainException>()
              .having((e) => e.field, 'field', 'initialPayment'),
        ),
      );
    });
  });
}
