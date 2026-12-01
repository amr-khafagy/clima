enum AppFailureKind {
  timeout,
  noConnection,
  serviceUnavailable,
  rateLimited,
  requestCancelled,
  invalidData,
  locationUnavailable,
  unknown,
}

/// Technology-independent failure categories exposed by repository contracts.
class AppFailure implements Exception {
  const AppFailure(this.kind, {this.statusCode});

  final AppFailureKind kind;

  /// Safe diagnostic metadata; response bodies and request URLs are excluded.
  final int? statusCode;
}
