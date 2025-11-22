import 'dart:convert';
import '../notification/slack_webhook.dart';
import '../storage/secure_store.dart';

abstract class NotificationRepository {
  /// Save SlackWebhook for a given settingId.
  Future<void> saveSlackWebhook(String settingId, SlackWebhook webhook);

  /// Load SlackWebhook for a given settingId, or null if none.
  Future<SlackWebhook?> loadSlackWebhook(String settingId);

  /// Delete stored webhook for settingId.
  Future<void> deleteSlackWebhook(String settingId);
}

class InMemoryNotificationRepository implements NotificationRepository {
  final SecureStore _secureStore;
  InMemoryNotificationRepository(this._secureStore);

  String _key(String settingId) => 'slack_webhook:$settingId';

  @override
  Future<void> saveSlackWebhook(String settingId, SlackWebhook webhook) async {
    final payload = jsonEncode({'url': webhook.url, 'displayName': webhook.displayName});
    await _secureStore.write(_key(settingId), payload);
  }

  @override
  Future<SlackWebhook?> loadSlackWebhook(String settingId) async {
    final s = await _secureStore.read(_key(settingId));
    if (s == null) return null;
    try {
      final m = jsonDecode(s) as Map<String, dynamic>;
      return SlackWebhook(url: m['url']?.toString() ?? '', displayName: m['displayName']?.toString());
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> deleteSlackWebhook(String settingId) async {
    await _secureStore.delete(_key(settingId));
  }
}
