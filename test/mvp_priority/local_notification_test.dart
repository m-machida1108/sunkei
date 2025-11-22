import 'package:test/test.dart';
import 'package:sunkei/mvp_priority/notification/local_notification.dart';

void main() {
  group('LocalNotification', () {
    test('toSystemPayload includes title and body and trigger', () {
      final n = LocalNotification(title: 'Hi', body: 'Done', triggerAt: DateTime.utc(2025,1,1));
      final payload = n.toSystemPayload();
      expect(payload['title'], equals('Hi'));
      expect(payload['body'], equals('Done'));
      expect(payload['triggerAt'], isNotNull);
    });

    test('empty title/body throws', () {
      expect(() => LocalNotification(title: '', body: 'x'), throwsArgumentError);
      expect(() => LocalNotification(title: 'x', body: ''), throwsArgumentError);
    });
  });
}
