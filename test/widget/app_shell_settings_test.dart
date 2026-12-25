import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:negocios_jm/app/app.dart';
import 'package:negocios_jm/features/settings/domain/business_settings.dart';
import 'package:negocios_jm/features/settings/domain/settings_repository.dart';
import 'package:negocios_jm/features/settings/presentation/settings_providers.dart';
import 'package:negocios_jm/features/settings/presentation/settings_screen.dart';

class _InMemorySettingsRepository implements SettingsRepository {
  _InMemorySettingsRepository(this._current) {
    _controller.add(_current);
  }

  BusinessSettings _current;
  final _controller = StreamController<BusinessSettings>.broadcast();

  @override
  Future<BusinessSettings> getSettings() async => _current;

  @override
  Stream<BusinessSettings> watchSettings() async* {
    yield _current;
    yield* _controller.stream;
  }

  @override
  Future<void> saveSettings(BusinessSettings settings) async {
    _current = settings;
    _controller.add(_current);
  }

  Future<void> dispose() => _controller.close();
}

void main() {
  testWidgets('muestra NavigationBar en móvil y el nombre del negocio',
      (tester) async {
    final repo = _InMemorySettingsRepository(
      BusinessSettings.defaults(now: DateTime(2026)),
    );
    addTearDown(repo.dispose);

    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [settingsRepositoryProvider.overrideWithValue(repo)],
        child: const NegociosJmApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
    expect(find.text('Mi Negocio'), findsOneWidget);
  });

  testWidgets('muestra NavigationRail en pantalla ancha (>= 600 dp)',
      (tester) async {
    final repo = _InMemorySettingsRepository(
      BusinessSettings.defaults(now: DateTime(2026)),
    );
    addTearDown(repo.dispose);

    tester.view.physicalSize = const Size(800, 600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [settingsRepositoryProvider.overrideWithValue(repo)],
        child: const NegociosJmApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('SettingsScreen valida nombre vacío y guarda cambios válidos',
      (tester) async {
    final repo = _InMemorySettingsRepository(
      BusinessSettings.defaults(now: DateTime(2026)),
    );
    addTearDown(repo.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [settingsRepositoryProvider.overrideWithValue(repo)],
        child: const MaterialApp(home: SettingsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final nameField = find.byType(TextField).at(0);
    await tester.enterText(nameField, '   ');
    await tester.tap(find.text('Guardar cambios'));
    await tester.pumpAndSettle();

    expect(find.text('Escribe el nombre de tu negocio.'), findsOneWidget);
    expect((await repo.getSettings()).businessName, 'Mi Negocio');

    await tester.enterText(nameField, 'Chupetes María');
    await tester.tap(find.text('Guardar cambios'));
    await tester.pumpAndSettle();

    expect((await repo.getSettings()).businessName, 'Chupetes María');
  });
}
