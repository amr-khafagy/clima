import 'dart:async';

import 'package:dio/dio.dart';
import 'package:geolocator/geolocator.dart';

import '../domain/models/app_failure.dart';

/// Converts data-source and plugin errors to failures understood by Domain.
abstract final class DataFailureMapper {
  static Future<T> guarded<T>(Future<T> Function() operation) async {
    try {
      return await operation();
    } catch (error, stackTrace) {
      Error.throwWithStackTrace(toDomain(error), stackTrace);
    }
  }

  static AppFailure toDomain(Object error) {
    if (error is AppFailure) return error;

    if (error is DioException) {
      switch (error.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
        case DioExceptionType.transformTimeout:
          return const AppFailure(AppFailureKind.timeout);
        case DioExceptionType.connectionError:
          return const AppFailure(AppFailureKind.noConnection);
        case DioExceptionType.badResponse:
          final status = error.response?.statusCode;
          if (status == 429) {
            return AppFailure(AppFailureKind.rateLimited, statusCode: status);
          }
          if (status != null && status >= 500) {
            return AppFailure(
              AppFailureKind.serviceUnavailable,
              statusCode: status,
            );
          }
          return AppFailure(AppFailureKind.unknown, statusCode: status);
        case DioExceptionType.cancel:
          return const AppFailure(AppFailureKind.requestCancelled);
        case DioExceptionType.badCertificate:
        case DioExceptionType.unknown:
          return const AppFailure(AppFailureKind.unknown);
      }
    }

    if (error is FormatException || error is TypeError) {
      return const AppFailure(AppFailureKind.invalidData);
    }
    if (error is TimeoutException) {
      return const AppFailure(AppFailureKind.timeout);
    }
    if (error is LocationServiceDisabledException ||
        error is PermissionDeniedException) {
      return const AppFailure(AppFailureKind.locationUnavailable);
    }
    return const AppFailure(AppFailureKind.unknown);
  }
}
