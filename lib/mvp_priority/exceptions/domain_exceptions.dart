class DomainException implements Exception {
  final String message;
  DomainException(this.message);
  @override
  String toString() => 'DomainException: $message';
}

class ValidationException extends DomainException {
  ValidationException(String message) : super(message);
}

class PersistenceException extends DomainException {
  PersistenceException(String message) : super(message);
}
