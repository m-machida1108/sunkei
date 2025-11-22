import 'package:test/test.dart';
import 'package:sunkei_test_samples/retry_policy.dart';

void main() {
  group('RetryPolicy.nextDelay', () {
    test('returns null for invalid attempt', () {
      final p = RetryPolicy();
      expect(p.nextDelay(0), isNull);
      expect(p.nextDelay(6), isNull); // default maxAttempts = 5
    });

    test('increases delay exponentially', () {
      final p = RetryPolicy(maxAttempts: 4, baseDelay: Duration(seconds: 1), jitterFactor: 0.0);
      final d1 = p.nextDelay(1)!.inSeconds;
      final d2 = p.nextDelay(2)!.inSeconds;
      final d3 = p.nextDelay(3)!.inSeconds;
      expect(d1, equals(1));
      expect(d2, equals(2));
      expect(d3, equals(4));
    });
  });
}
