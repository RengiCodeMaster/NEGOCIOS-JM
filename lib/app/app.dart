import 'package:flutter/material.dart';
import 'package:negocios_jm/app/navigation/app_shell.dart';
import 'package:negocios_jm/app/theme/app_theme.dart';

class NegociosJmApp extends StatelessWidget {
  const NegociosJmApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Negocios JM',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: const AppShell(),
    );
  }
}
