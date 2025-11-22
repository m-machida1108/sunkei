import 'message_template.dart';
import 'slack_webhook.dart';
import 'package:sunkei/mvp_priority/notification/notification_service.dart';

class NotificationSetting {
  final String id;
  bool enableLocal;
  bool enableSlack;
  SlackWebhook? slackWebhook;
  String? messageTemplateId;

  NotificationSetting({
    required this.id,
    this.enableLocal = true,
    this.enableSlack = false,
    this.slackWebhook,
    this.messageTemplateId,
  });

  /// Based on a timer event (map containing at least 'label' and 'duration'),
  /// produce a list of NotificationRequest objects to be sent.
  List<NotificationRequest> applyFor(Map<String, dynamic> timerEvent, MessageTemplate? template) {
    final List<NotificationRequest> out = [];
    final label = timerEvent['label']?.toString() ?? '';
    final duration = timerEvent['duration']?.toString() ?? '';

    final msg = template != null
        ? template.render({'label': label, 'duration': duration})
        : 'Timer "$label" finished after $duration minutes.';

    if (enableLocal) {
      out.add(NotificationRequest(channel: 'local', title: 'Timer finished', body: msg));
    }

    if (enableSlack && slackWebhook != null) {
      out.add(NotificationRequest(
        channel: 'slack',
        title: 'Timer finished',
        body: msg,
        meta: {'webhook': slackWebhook!.url},
      ));
    }

    return out;
  }

  void updateSlackWebhook(SlackWebhook webhook) {
    slackWebhook = webhook;
  }

  void toggleLocal(bool enable) {
    enableLocal = enable;
  }
}
