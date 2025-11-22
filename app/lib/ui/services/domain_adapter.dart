// Adapter layer to call domain services from the UI.
// This file provides a small bridge to the domain `TimerCollection`.

import 'package:sunkei/mvp_priority/entities/timer_preset.dart';
import 'package:sunkei/mvp_priority/repositories/timer_collection.dart';
import 'package:sunkei/mvp_priority/orchestrator/notification_coordinator.dart';
import 'package:sunkei/mvp_priority/notification/notifiers/local_notifier.dart';
import 'package:sunkei/mvp_priority/notification/notifiers/slack_notifier.dart';
import 'package:sunkei/mvp_priority/notification/notification_setting.dart';
import 'package:sunkei/mvp_priority/notification/message_template.dart';
import 'package:sunkei/mvp_priority/notification/notification_service.dart';
import 'package:sunkei/mvp_priority/repositories/notification_repository.dart';
import 'package:sunkei/mvp_priority/storage/secure_store.dart';
import 'package:sunkei/mvp_priority/notification/slack_webhook.dart';

class DomainAdapter {
  final TimerCollection _collection;
  final NotificationRepository _notificationRepository;

  DomainAdapter({TimerCollection? collection, NotificationRepository? notificationRepository, SecureStore? secureStore})
      : _collection = collection ?? InMemoryTimerCollection(),
        _notificationRepository = notificationRepository ?? InMemoryNotificationRepository(secureStore ?? InMemorySecureStore());

  List<TimerPreset> listPresets() => _collection.listPresets();

  void addPreset(TimerPreset preset, {bool overwrite = false}) {
    _collection.addPreset(preset, overwrite: overwrite);
    _collection.save();
  }

  void removePreset(String id) {
    _collection.removePreset(id);
    _collection.save();
  }

  /// Notify using default NotificationCoordinator setup.
  /// Returns map of channel->success.
  Future<Map<String, bool>> notifyForTimerEvent(Map<String, dynamic> timerEvent, {MessageTemplate? template, NotificationSetting? setting}) async {
    // Load persisted webhook if present and apply to setting
    final NotificationSetting useSetting = setting ?? NotificationSetting(id: 'default', enableLocal: true, enableSlack: false);
    if (useSetting.enableSlack) {
      final webhook = await _notificationRepository.loadSlackWebhook(useSetting.id);
      if (webhook != null) useSetting.updateSlackWebhook(webhook);
    }
    final coord = NotificationCoordinator(slackNotifier: SlackNotifier(), localNotifier: LocalNotifier());
    return await coord.notifyForTimerEvent(useSetting, timerEvent, template);
  }

  Future<void> saveSlackWebhook(String settingId, String url, {String? displayName}) async {
    final webhook = SlackWebhook(url: url, displayName: displayName);
    await _notificationRepository.saveSlackWebhook(settingId, webhook);
  }

  Future<SlackWebhook?> loadSlackWebhook(String settingId) async {
    return await _notificationRepository.loadSlackWebhook(settingId);
  }
}
