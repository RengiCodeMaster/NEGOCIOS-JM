import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:negocios_jm/app/app.dart';
import 'package:negocios_jm/app/di/app_providers.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    ProviderScope(
      overrides: buildAppOverrides(),
      child: const NegociosJmApp(),
    ),
  );
}
