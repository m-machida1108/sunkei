// Adapter layer to call domain services from the UI.
// This file provides a small bridge to the domain `TimerCollection`.

import 'package:sunkei/mvp_priority/entities/timer_preset.dart';
import 'package:sunkei/mvp_priority/entities/sequence.dart';
import 'package:sunkei/mvp_priority/repositories/timer_collection.dart';
import 'package:sunkei/mvp_priority/repositories/sequence_repository.dart';
import 'package:sunkei/mvp_priority/orchestrator/notification_coordinator.dart';
import 'package:sunkei/mvp_priority/notification/notifiers/local_notifier.dart';
import 'package:sunkei/mvp_priority/notification/notifiers/slack_notifier.dart';
import 'package:sunkei/mvp_priority/notification/notification_setting.dart';
import 'package:sunkei/mvp_priority/notification/message_template.dart';
import 'package:sunkei/mvp_priority/repositories/notification_repository.dart';
import 'package:sunkei/mvp_priority/storage/secure_store.dart';
import 'package:sunkei/mvp_priority/notification/slack_webhook.dart';

class DomainAdapter {
  final TimerCollection _collection;
  final NotificationRepository _notificationRepository;
  final SequenceRepository _sequenceRepository;

  DomainAdapter({
    TimerCollection? collection,
    NotificationRepository? notificationRepository,
    SecureStore? secureStore,
    SequenceRepository? sequenceRepository,
  })  : _collection = collection ?? InMemoryTimerCollection(),
        _notificationRepository = notificationRepository ?? InMemoryNotificationRepository(secureStore ?? InMemorySecureStore()),
        _sequenceRepository = sequenceRepository ?? InMemorySequenceRepository();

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
    // Load persisted webhook; if present auto-enable Slack
    final NotificationSetting useSetting = setting ?? NotificationSetting(id: 'default', enableLocal: true);
    final webhook = await _notificationRepository.loadSlackWebhook(useSetting.id);
    if (webhook != null) {
      useSetting.enableSlack = true;
      useSetting.updateSlackWebhook(webhook);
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

  // Sequence management
  List<Sequence> listSequences() => _sequenceRepository.list();

  void addSequence(Sequence sequence) {
    _sequenceRepository.add(sequence);
  }

  void updateSequence(Sequence sequence) {
    _sequenceRepository.update(sequence);
  }

  void removeSequence(String id) {
    _sequenceRepository.remove(id);
  }

  Sequence? findSequence(String id) => _sequenceRepository.find(id);
}
