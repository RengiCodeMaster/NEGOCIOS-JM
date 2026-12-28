import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:negocios_jm/core/utils/currency_formatter.dart';
import 'package:negocios_jm/features/settings/domain/business_settings.dart';
import 'package:negocios_jm/features/settings/domain/backup_repository.dart';
import 'package:negocios_jm/features/settings/domain/save_business_settings_use_case.dart';
import 'package:negocios_jm/features/settings/domain/settings_repository.dart';

/// Inyectado en la raíz (`lib/app/di/app_providers.dart`) para no acoplar presentation a data.
final backupRepositoryProvider = Provider<BackupRepository>(
  (ref) => throw UnimplementedError('Falta el servicio de respaldo.'),
);

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => throw UnimplementedError(
    'settingsRepositoryProvider debe sobrescribirse en ProviderScope.',
  ),
);

final saveBusinessSettingsUseCaseProvider = Provider<SaveBusinessSettingsUseCase>(
  (ref) => SaveBusinessSettingsUseCase(ref.watch(settingsRepositoryProvider)),
);

final businessSettingsStreamProvider = StreamProvider<BusinessSettings>(
  (ref) => ref.watch(settingsRepositoryProvider).watchSettings(),
);

final currencyFormatterProvider = Provider<CurrencyFormatter>(
  (ref) => CurrencyFormatter(),
);
