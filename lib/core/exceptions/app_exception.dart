class AppException implements Exception {
  final String message;
  final ExceptionType type;
  final dynamic originalError;

  AppException(
      this.message, {
        this.type = ExceptionType.unknown,
        this.originalError,
      });

  @override
  String toString() => message;

  // Helper methods for easy UI checking
  bool get isNetworkError => type == ExceptionType.network;
  bool get isServerError => type == ExceptionType.server;
  bool get isTimeout => type == ExceptionType.timeout;
  bool get isParsingError => type == ExceptionType.parsing;
}

enum ExceptionType {
  network,           // No internet, timeout, connection failed → Use cache
  server,            // Server error (5xx, bad response)
  notFound,          // 404 - Resource not found
  parsing,           // HTML parsing / data extraction failed
  timeout,
  unknown,
}