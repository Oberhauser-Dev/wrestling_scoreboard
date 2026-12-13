/// The request conflicts with the current state, e.g. if an entity is still in use.
class ConflictException implements Exception {
  String message;

  ConflictException(this.message);

  @override
  String toString() {
    return 'ConflictException(message: "$message")';
  }
}

class InvalidParameterException implements Exception {
  String message;

  InvalidParameterException(this.message);

  @override
  String toString() {
    return 'InvalidParameterException(message: "$message")';
  }
}

/// The requested entity does not exist.
class NotFoundException extends InvalidParameterException {
  NotFoundException(super.message);

  @override
  String toString() {
    return 'NotFoundException(message: "$message")';
  }
}
