class TrailerDiagnostics {
  TrailerDiagnostics._();

  static String? lastError;

  static void record(String message) {
    lastError = message;
  }

  static void clear() {
    lastError = null;
  }
}
