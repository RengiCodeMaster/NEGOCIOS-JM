import 'package:negocios_jm/core/errors/domain_exception.dart';

class Category {
  const Category({
    required this.id,
    required this.name,
    required this.createdAt,
  });

  static const int maxNameLength = 40;

  final int id;
  final String name;
  final DateTime createdAt;

  static String validateName(String raw) {
    final clean = raw.trim();
    if (clean.isEmpty) {
      throw const DomainException(
        'Escribe un nombre para la categoría.',
        field: 'categoryName',
      );
    }
    if (clean.length > maxNameLength) {
      throw const DomainException(
        'La categoría no puede superar $maxNameLength caracteres.',
        field: 'categoryName',
      );
    }
    return clean;
  }
}
