import 'package:test/test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sunkei/mvp_priority/notification/notifiers/slack_notifier_http.dart';
import 'package:sunkei/mvp_priority/notification/notification_service.dart';

void main() {
  group('SlackNotifierHttp', () {
    test('returns true on 200', () async {
      final mockClient = MockClient((req) async {
        return http.Response('', 200);
      });
      final notifier = SlackNotifierHttp(client: mockClient);
      final ok = await notifier.send(NotificationRequest(channel: 'slack', title: '', body: 'hi', meta: {'webhook': 'https://hooks.example/'}));
      expect(ok, isTrue);
    });

    test('returns false on non-2xx', () async {
      final mockClient = MockClient((req) async {
        return http.Response('error', 500);
      });
      final notifier = SlackNotifierHttp(client: mockClient);
      final ok = await notifier.send(NotificationRequest(channel: 'slack', title: '', body: 'hi', meta: {'webhook': 'https://hooks.example/'}));
      expect(ok, isFalse);
    });

    test('returns false on invalid url', () async {
      final notifier = SlackNotifierHttp();
      final ok = await notifier.send(NotificationRequest(channel: 'slack', title: '', body: 'hi', meta: {'webhook': 'not-a-url'}));
      expect(ok, isFalse);
    });
  });
}
