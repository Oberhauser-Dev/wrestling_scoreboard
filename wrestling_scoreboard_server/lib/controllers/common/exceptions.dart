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
