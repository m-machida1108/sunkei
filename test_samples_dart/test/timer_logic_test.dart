import 'package:test/test.dart';
import 'package:sunkei_test_samples/timer_logic.dart';

void main() {
  group('TimerLogic.remainingSeconds', () {
    test('returns full duration before start', () {
      final start = DateTime(2025, 11, 16, 10, 0, 0);
      final now = DateTime(2025, 11, 16, 9, 59, 0);
      final rem = TimerLogic.remainingSeconds(60, start, now);
      expect(rem, equals(60 * 60));
    });

    test('counts down correctly', () {
      final start = DateTime(2025, 11, 16, 10, 0, 0);
      final now = DateTime(2025, 11, 16, 10, 30, 0);
      final rem = TimerLogic.remainingSeconds(60, start, now);
      expect(rem, equals(30 * 60));
    });

    test('does not go negative after end', () {
      final start = DateTime(2025, 11, 16, 10, 0, 0);
      final now = DateTime(2025, 11, 16, 11, 10, 0);
      final rem = TimerLogic.remainingSeconds(60, start, now);
      expect(rem, equals(0));
    });
  });
}
