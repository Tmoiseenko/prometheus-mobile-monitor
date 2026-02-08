import 'package:flutter_test/flutter_test.dart';
import 'package:prometheus_mobile_monitor/core/error/failures.dart';

void main() {
  group('Failure classes', () {
    test('NetworkFailure should be created with message', () {
      const failure = NetworkFailure('Network error');
      
      expect(failure.message, 'Network error');
      expect(failure.code, null);
      expect(failure.originalError, null);
    });

    test('ServerFailure should be created with message and code', () {
      const failure = ServerFailure('Server error', code: '500');
      
      expect(failure.message, 'Server error');
      expect(failure.code, '500');
    });

    test('AuthFailure should be created with all parameters', () {
      const failure = AuthFailure(
        'Auth error',
        code: 'AUTH_001',
        originalError: 'Original error',
      );
      
      expect(failure.message, 'Auth error');
      expect(failure.code, 'AUTH_001');
      expect(failure.originalError, 'Original error');
    });

    test('Failures with same properties should be equal', () {
      const failure1 = NetworkFailure('Network error');
      const failure2 = NetworkFailure('Network error');
      
      expect(failure1, equals(failure2));
    });

    test('Failures with different properties should not be equal', () {
      const failure1 = NetworkFailure('Network error');
      const failure2 = NetworkFailure('Different error');
      
      expect(failure1, isNot(equals(failure2)));
    });
  });
}
