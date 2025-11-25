import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../services/domain_adapter.dart';
import 'package:sunkei/mvp_priority/storage/secure_store.dart';
import 'package:sunkei/mvp_priority/storage/flutter_secure_store_adapter.dart';
import 'package:sunkei/mvp_priority/repositories/notification_repository.dart';
import 'package:sunkei/mvp_priority/orchestrator/notification_coordinator.dart';
import 'package:sunkei/mvp_priority/notification/notifiers/slack_notifier.dart';
import 'package:sunkei/mvp_priority/notification/notifiers/local_notifier.dart';
import 'templates_notifier.dart';
import 'sequences_notifier.dart';
import 'package:uuid/uuid.dart';
import 'package:sunkei/mvp_priority/notification/message_template.dart';
import 'package:sunkei/mvp_priority/entities/sequence.dart';

final secureStoreProvider = Provider<SecureStore>((_) {
  const storage = FlutterSecureStorage();
  return FlutterSecureStoreAdapter(storage);
});

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) => InMemoryNotificationRepository(ref.read(secureStoreProvider)));

final slackNotifierProvider = Provider((_) => SlackNotifier());
final localNotifierProvider = Provider((_) => LocalNotifier());

final notificationCoordinatorProvider = Provider<NotificationCoordinator>((ref) => NotificationCoordinator(slackNotifier: ref.read(slackNotifierProvider), localNotifier: ref.read(localNotifierProvider)));

// Placeholder providers. We'll connect these to the domain adapters later.
final appTitleProvider = Provider<String>((_) => 'Sunkei');

final domainAdapterProvider = Provider<DomainAdapter>((ref) => DomainAdapter(
			notificationRepository: ref.read(notificationRepositoryProvider),
			secureStore: ref.read(secureStoreProvider),
		));

// Templates state
final templatesProvider = StateNotifierProvider<TemplatesNotifier, List<MessageTemplate>>((ref) => TemplatesNotifier());

final uuidProvider = Provider((_) => const Uuid());

// Sequences state
final sequencesProvider = StateNotifierProvider<SequencesNotifier, List<Sequence>>((ref) => SequencesNotifier());
