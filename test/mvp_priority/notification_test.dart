import 'package:test/test.dart';
import 'package:sunkei/mvp_priority/notification/notification_setting.dart';
import 'package:sunkei/mvp_priority/notification/message_template.dart';
import 'package:sunkei/mvp_priority/notification/slack_webhook.dart';
import 'package:sunkei/mvp_priority/notification/notification_service.dart';
import 'package:sunkei/mvp_priority/orchestrator/notification_coordinator.dart';

// Mock notifiers for testing
class MockSlackNotifier implements NotificationService {
  @override
  Future<bool> send(NotificationRequest request) async => true;
}

class MockLocalNotifier implements NotificationService {
  @override
  Future<bool> send(NotificationRequest request) async => true;
}

void main() {
  group('NotificationSetting & Coordinator', () {
    test('applyFor produces slack and local requests and coordinator sends them', () async {
      final setting = NotificationSetting(id: 'n1', enableLocal: true, enableSlack: true);
      setting.updateSlackWebhook(SlackWebhook(url: 'https://hooks.slack.com/services/XXX'));

      final template = MessageTemplate(id: 't1', template: 'Done: {label} ({duration}m)');
      final timerEvent = {'label': 'Task', 'duration': 25};

      final coord = NotificationCoordinator(
        slackNotifier: MockSlackNotifier(),
        localNotifier: MockLocalNotifier(),
      );

      final results = await coord.notifyForTimerEvent(setting, timerEvent, template);
      expect(results['local'], isTrue);
      expect(results['slack'], isTrue);
    });

    test('slack disabled produces only local', () async {
      final setting = NotificationSetting(id: 'n2', enableLocal: true, enableSlack: false);
      final template = MessageTemplate(id: 't2', template: 'X');
      final timerEvent = {'label': 'X', 'duration': 1};
      final coord = NotificationCoordinator(
        slackNotifier: MockSlackNotifier(), 
        localNotifier: MockLocalNotifier()
      );
      final results = await coord.notifyForTimerEvent(setting, timerEvent, template);
      expect(results.containsKey('slack'), isFalse);
      expect(results['local'], isTrue);
    });
  });
}
