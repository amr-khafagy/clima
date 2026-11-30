import 'dart:developer' as developer;

import 'package:dio/dio.dart';

/// Converts internal failures to safe, user-facing messages and logs only
/// non-sensitive diagnostic metadata.
abstract final class AppErrorHandler {
  static String userMessage(Object error) {
    if (error is DioException) {
      switch (error.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
          return 'The request took too long. Check your connection and try again.';
        case DioExceptionType.connectionError:
          return 'Could not connect. Check your internet connection and try again.';
        case DioExceptionType.badResponse:
          final statusCode = error.response?.statusCode;
          if (statusCode == 429) {
            return 'The service is busy. Please try again shortly.';
          }
          if (statusCode != null && statusCode >= 500) {
            return 'The weather service is temporarily unavailable.';
          }
          return 'Could not load the requested information. Please try again.';
        case DioExceptionType.cancel:
          return 'The request was cancelled. Please try again.';
        case DioExceptionType.transformTimeout:
          return 'The service response took too long to process. Please try again.';
        case DioExceptionType.badCertificate:
        case DioExceptionType.unknown:
          return 'Something went wrong. Please try again.';
        case DioExceptionType.transformTimeout:
          // TODO: Handle this case.
          throw UnimplementedError();
      }
    }

    if (error is FormatException || error is TypeError) {
      return 'The service returned data we could not read. Please try again later.';
    }

    return 'Something went wrong. Please try again.';
  }

  static void logFailure({
    required String operation,
    required Object error,
    required StackTrace stackTrace,
  }) {
    // Do not log error.toString(): Dio errors can contain URLs, coordinates,
    // query parameters, or response bodies.
    final safeDetails = switch (error) {
      DioException dioError =>
        'dioType=${dioError.type.name}, '
            'statusCode=${dioError.response?.statusCode ?? 'none'}',
      FormatException() => 'formatError',
      TypeError() => 'typeError',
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
