import 'package:negocios_jm/features/settings/domain/business_settings.dart';
import 'package:negocios_jm/features/settings/domain/settings_repository.dart';

/// Valida y guarda la configuración del negocio en la base local.
class SaveBusinessSettingsUseCase {
  const SaveBusinessSettingsUseCase(this._repository);

  final SettingsRepository _repository;

  Future<BusinessSettings> call({
    required String businessName,
    required String currencySymbol,
    required int defaultLowStockThreshold,
    DateTime? now,
  }) async {
    final validated = BusinessSettings.validated(
      businessName: businessName,
      currencySymbol: currencySymbol,
      defaultLowStockThreshold: defaultLowStockThreshold,
      updatedAt: now,
    );
    await _repository.saveSettings(validated);
    return validated;
  }
}
