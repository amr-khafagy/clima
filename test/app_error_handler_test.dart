import 'package:clima/src/domain/models/app_failure.dart';
import 'package:clima/src/state/app_error_handler.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppErrorHandler', () {
    test('maps timeout failures to a friendly message', () {
      expect(
        AppErrorHandler.userMessage(const AppFailure(AppFailureKind.timeout)),
        'The request took too long. Check your connection and try again.',
      );
    });

    test('maps invalid data without exposing technical details', () {
      expect(
        AppErrorHandler.userMessage(
          const AppFailure(AppFailureKind.invalidData),
        ),
        'The service returned data we could not read. Please try again later.',
      );
    });

    test('does not expose arbitrary exception messages', () {
      expect(
        AppErrorHandler.userMessage(Exception('secret request details')),
        'Something went wrong. Please try again.',
      );
    });
  });
}
