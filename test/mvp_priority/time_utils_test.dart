import 'package:test/test.dart';
import 'package:sunkei/mvp_priority/utils/time_utils.dart';

void main() {
  group('TimeUtils', () {
    test('minutesToSeconds and format', () {
      expect(TimeUtils.minutesToSeconds(1), equals(60));
      expect(TimeUtils.formatMmSs(65), equals('01:05'));
    });

    test('remainingSecondsFromStart', () {
      final start = DateTime.utc(2025, 1, 1, 0, 0, 0);
      final now = DateTime.utc(2025, 1, 1, 0, 0, 30);
      final rem = TimeUtils.remainingSecondsFromStart(1, start, now);
      expect(rem, equals(30));
    });
  });
}
