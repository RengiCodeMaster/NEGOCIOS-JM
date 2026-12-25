import 'package:negocios_jm/features/settings/domain/business_settings.dart';

abstract interface class SettingsRepository {
  Future<BusinessSettings> getSettings();
  Stream<BusinessSettings> watchSettings();
  Future<void> saveSettings(BusinessSettings settings);
}
