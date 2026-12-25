/// Error de validación o regla de negocio en la capa de dominio.
class DomainException implements Exception {
  const DomainException(this.message, {this.field});

  final String message;
  final String? field;

  @override
  String toString() => message;
}
