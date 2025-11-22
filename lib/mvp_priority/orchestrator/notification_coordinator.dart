import '../notification/notification_setting.dart';
import '../notification/message_template.dart';
import '../notification/notification_service.dart';

class NotificationCoordinator {
  final NotificationService slackNotifier;
  final NotificationService localNotifier;

  NotificationCoordinator({required this.slackNotifier, required this.localNotifier});

  /// Apply settings for the given timerEvent and send notifications.
  /// Returns a map channel->success.
  Future<Map<String, bool>> notifyForTimerEvent(
    NotificationSetting setting,
    Map<String, dynamic> timerEvent,
    MessageTemplate? template,
  ) async {
    final requests = setting.applyFor(timerEvent, template);
    final Map<String, bool> results = {};
    for (final r in requests) {
      if (r.channel == 'slack') {
        results['slack'] = await slackNotifier.send(r);
      } else if (r.channel == 'local') {
        results['local'] = await localNotifier.send(r);
      } else {
        results[r.channel] = false;
      }
    }
    return results;
  }
}
