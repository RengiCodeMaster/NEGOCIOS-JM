import 'package:flutter_test/flutter_test.dart';
import 'package:negocios_jm/core/errors/domain_exception.dart';
import 'package:negocios_jm/features/settings/domain/business_settings.dart';
import 'package:negocios_jm/features/settings/domain/save_business_settings_use_case.dart';
import 'package:negocios_jm/features/settings/domain/settings_repository.dart';

class _FakeSettingsRepository implements SettingsRepository {
  BusinessSettings _current = BusinessSettings.defaults(now: DateTime(2026));

  @override
  Future<BusinessSettings> getSettings() async => _current;

  @override
  Future<void> saveSettings(BusinessSettings settings) async {
    _current = settings;
  }

  @override
  Stream<BusinessSettings> watchSettings() => Stream.value(_current);
}

void main() {
  group('BusinessSettings validación', () {
    test('crea valores por defecto esperados', () {
      final defaults = BusinessSettings.defaults(now: DateTime(2026));
      expect(defaults.businessName, 'Mi Negocio');
      expect(defaults.currencySymbol, 'S/');
      expect(defaults.defaultLowStockThreshold, 5);
    });

    test('guarda valores válidos recortando espacios', () async {
      final repo = _FakeSettingsRepository();
      final useCase = SaveBusinessSettingsUseCase(repo);

      final saved = await useCase(
        businessName: '  Chupetes María  ',
        currencySymbol: ' \$ ',
        defaultLowStockThreshold: 4,
        now: DateTime(2026, 12, 25),
      );

      expect(saved.businessName, 'Chupetes María');
      expect(saved.currencySymbol, '\$');
      expect(saved.defaultLowStockThreshold, 4);
      expect((await repo.getSettings()).businessName, 'Chupetes María');
    });

    test('rechaza nombre vacío sin sobrescribir datos', () async {
      final repo = _FakeSettingsRepository();
      final useCase = SaveBusinessSettingsUseCase(repo);

      expect(
        () => useCase(
          businessName: '   ',
          currencySymbol: 'S/',
          defaultLowStockThreshold: 5,
        ),
        throwsA(
          isA<DomainException>().having((e) => e.field, 'field', 'businessName'),
        ),
      );
      expect((await repo.getSettings()).businessName, 'Mi Negocio');
    });

    test('rechaza moneda vacía', () {
      expect(
        () => BusinessSettings.validated(
          businessName: 'Chupetes María',
          currencySymbol: ' ',
          defaultLowStockThreshold: 5,
        ),
        throwsA(
          isA<DomainException>().having((e) => e.field, 'field', 'currencySymbol'),
        ),
      );
    });

    test('rechaza umbral de stock negativo', () {
      expect(
        () => BusinessSettings.validated(
          businessName: 'Chupetes María',
          currencySymbol: 'S/',
          defaultLowStockThreshold: -1,
        ),
        throwsA(
          isA<DomainException>()
              .having((e) => e.field, 'field', 'defaultLowStockThreshold'),
        ),
      );
    });

    test('rechaza nombre mayor a 60 caracteres', () {
      expect(
        () => BusinessSettings.validated(
          businessName: 'A' * 61,
          currencySymbol: 'S/',
          defaultLowStockThreshold: 5,
        ),
        throwsA(
          isA<DomainException>().having((e) => e.field, 'field', 'businessName'),
        ),
      );
    });

    test('rechaza moneda mayor a 5 caracteres', () {
      expect(
        () => BusinessSettings.validated(
          businessName: 'Chupetes María',
          currencySymbol: 'SOLES!',
          defaultLowStockThreshold: 5,
        ),
        throwsA(
          isA<DomainException>().having((e) => e.field, 'field', 'currencySymbol'),
        ),
      );
    });
  });
}
