import 'dart:developer' as developer;

import '../domain/models/app_failure.dart';

/// Converts internal failures to safe, user-facing messages and logs only
/// non-sensitive diagnostic metadata.
abstract final class AppErrorHandler {
  static String userMessage(Object error) {
    if (error is AppFailure) {
      return switch (error.kind) {
        AppFailureKind.timeout =>
          'The request took too long. Check your connection and try again.',
        AppFailureKind.noConnection =>
          'Could not connect. Check your internet connection and try again.',
        AppFailureKind.serviceUnavailable =>
          'The weather service is temporarily unavailable.',
        AppFailureKind.rateLimited =>
          'The service is busy. Please try again shortly.',
        AppFailureKind.requestCancelled =>
          'The request was cancelled. Please try again.',
        AppFailureKind.invalidData => 'The service returned data we could not read. Please try again later.',
        AppFailureKind.locationUnavailable =>
          'Could not get your location. Check your permission and try again.',
        AppFailureKind.unknown => 'Something went wrong. Please try again.',
      };
    }

    return 'Something went wrong. Please try again.';
  }

  static void logFailure({
    required String operation,
    required Object error,
    required StackTrace stackTrace,
  }) {
    final safeDetails = switch (error) {
      AppFailure failure =>
        'failure=${failure.kind.name}, '
            'statusCode=${failure.statusCode ?? 'none'}',
      _ => 'errorType=${error.runtimeType}',
    };
    developer.log(
      '$operation failed ($safeDetails)',
      name: 'clima',
      level: 1000,
      stackTrace: stackTrace,
    );
  }
}
