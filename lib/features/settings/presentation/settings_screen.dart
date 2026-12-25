import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:negocios_jm/core/errors/domain_exception.dart';
import 'package:negocios_jm/features/settings/domain/business_settings.dart';
import 'package:negocios_jm/features/settings/presentation/settings_providers.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _nameController = TextEditingController();
  final _currencyController = TextEditingController();
  final _thresholdController = TextEditingController();

  bool _initialized = false;
  bool _saving = false;
  String? _nameError;
  String? _currencyError;
  String? _thresholdError;

  @override
  void dispose() {
    _nameController.dispose();
    _currencyController.dispose();
    _thresholdController.dispose();
    super.dispose();
  }

  void _syncInitialValues(BusinessSettings settings) {
    if (_initialized) return;
    _initialized = true;
    _nameController.text = settings.businessName;
    _currencyController.text = settings.currencySymbol;
    _thresholdController.text = settings.defaultLowStockThreshold.toString();
  }

  Future<void> _save() async {
    setState(() {
      _nameError = null;
      _currencyError = null;
      _thresholdError = null;
    });

    final thresholdRaw = _thresholdController.text.trim();
    final threshold = int.tryParse(thresholdRaw);
    if (threshold == null) {
      setState(() {
        _thresholdError = 'Ingresa un número entero válido (0 o mayor).';
      });
      return;
    }

    setState(() => _saving = true);
    try {
      await ref.read(saveBusinessSettingsUseCaseProvider)(
        businessName: _nameController.text,
        currencySymbol: _currencyController.text,
        defaultLowStockThreshold: threshold,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ajustes guardados en tu teléfono.')),
      );
    } on DomainException catch (error) {
      if (!mounted) return;
      setState(() {
        switch (error.field) {
          case 'businessName':
            _nameError = error.message;
          case 'currencySymbol':
            _currencyError = error.message;
          case 'defaultLowStockThreshold':
            _thresholdError = error.message;
          default:
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(error.message)),
            );
        }
      });
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final settingsAsync = ref.watch(businessSettingsStreamProvider);
    final formatter = ref.watch(currencyFormatterProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Ajustes del negocio')),
      body: settingsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('No se pudieron cargar los ajustes: $error'),
          ),
        ),
        data: (settings) {
          _syncInitialValues(settings);
          final previewCurrency = _currencyController.text.trim().isEmpty
              ? settings.currencySymbol
              : _currencyController.text.trim();
          final preview = formatter.format(48.5, symbol: previewCurrency);

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Datos básicos',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _nameController,
                        textCapitalization: TextCapitalization.words,
                        decoration: InputDecoration(
                          labelText: 'Nombre de tu negocio',
                          hintText: 'Ej. Chupetes María',
                          errorText: _nameError,
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _currencyController,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          labelText: 'Símbolo de moneda',
                          hintText: 'Ej. S/ o \$',
                          errorText: _currencyError,
                          helperText: 'Vista previa: $preview',
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _thresholdController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'Aviso de stock bajo (unidades)',
                          hintText: '5',
                          errorText: _thresholdError,
                          helperText:
                              'Te avisaremos cuando un producto tenga esta cantidad o menos.',
                        ),
                      ),
                      const SizedBox(height: 20),
                      FilledButton(
                        onPressed: _saving ? null : _save,
                        child: _saving
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('Guardar cambios'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      const Icon(Icons.offline_pin_rounded),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Tus datos viven solo en este teléfono (100 % offline). El respaldo local se agregará en el corte 07.',
                          style: Theme.of(context).textTheme.bodySmall,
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
