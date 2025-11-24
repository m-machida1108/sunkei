import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('sunkei_running_end is persisted and readable', () async {
    final now = DateTime.now();
    final endTime = now.add(const Duration(seconds: 5)).millisecondsSinceEpoch;

    // Set mock initial values for SharedPreferences
    SharedPreferences.setMockInitialValues({'sunkei_running_end': endTime});

    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getInt('sunkei_running_end');

    expect(stored, isNotNull);
    expect(stored, equals(endTime));

    final remaining = stored! - DateTime.now().millisecondsSinceEpoch;
    // remaining should be positive (a few seconds) at test runtime
    expect(remaining, greaterThan(0));
  });
}
