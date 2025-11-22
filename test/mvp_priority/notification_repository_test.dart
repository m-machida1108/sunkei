import 'package:test/test.dart';
import 'package:sunkei/mvp_priority/repositories/notification_repository.dart';
import 'package:sunkei/mvp_priority/storage/secure_store.dart';
import 'package:sunkei/mvp_priority/notification/slack_webhook.dart';

void main() {
  group('InMemoryNotificationRepository', () {
    test('save/load/delete webhook', () async {
      final store = InMemorySecureStore();
      final repo = InMemoryNotificationRepository(store);
      final id = 'user1';
      final webhook = SlackWebhook(url: 'https://hooks.example/x', displayName: 'team');

      expect(await repo.loadSlackWebhook(id), isNull);
      await repo.saveSlackWebhook(id, webhook);
      final loaded = await repo.loadSlackWebhook(id);
      expect(loaded, isNotNull);
      expect(loaded!.url, equals(webhook.url));
      expect(loaded.displayName, equals(webhook.displayName));

      await repo.deleteSlackWebhook(id);
      expect(await repo.loadSlackWebhook(id), isNull);
    });
  });
}
