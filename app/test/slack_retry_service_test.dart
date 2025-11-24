import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sunkei_app/ui/services/slack_retry_service.dart';
import 'package:sunkei_app/ui/services/domain_adapter.dart';

class FakeAdapter extends DomainAdapter {
  int calls = 0;
  FakeAdapter() : super();

  @override
  Future<Map<String, bool>> notifyForTimerEvent(Map<String, dynamic> timerEvent, {dynamic template, dynamic setting}) async {
    calls++;
    if (calls == 1) throw Exception('simulated network');
    return {'slack': true};
  }
}

void main() {
  test('SlackRetryService retries and clears pending on success', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    final event = {'label': 'T', 'duration': 1};
    final stored = {'event': event, 'attempts': 0, 'nextAttemptAt': null};
    await prefs.setString('sunkei_pending_slack', jsonEncode(stored));

    final adapter = FakeAdapter();

    // First flush: adapter will throw, so pending remains and attempts increments
    final first = await SlackRetryService.flushWithAdapter(adapter);
    expect(first, isFalse);
    final p1 = jsonDecode(prefs.getString('sunkei_pending_slack')!);
    expect(p1['attempts'], 1);

    // Simulate that nextAttemptAt has passed
    p1['nextAttemptAt'] = DateTime.now().subtract(const Duration(seconds: 1)).millisecondsSinceEpoch;
    await prefs.setString('sunkei_pending_slack', jsonEncode(p1));

    // Second flush: adapter succeeds and pending should be cleared
    final second = await SlackRetryService.flushWithAdapter(adapter);
    expect(second, isTrue);
    expect(prefs.getString('sunkei_pending_slack'), isNull);
  });
}
