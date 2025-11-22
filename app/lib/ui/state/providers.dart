import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/domain_adapter.dart';
import 'package:sunkei/mvp_priority/storage/secure_store.dart';
import 'package:sunkei/mvp_priority/repositories/notification_repository.dart';
import 'package:sunkei/mvp_priority/repositories/timer_collection.dart';
import 'package:sunkei/mvp_priority/orchestrator/notification_coordinator.dart';
import 'package:sunkei/mvp_priority/notification/notifiers/slack_notifier.dart';
import 'package:sunkei/mvp_priority/notification/notifiers/local_notifier.dart';
import 'templates_notifier.dart';
import 'package:uuid/uuid.dart';
import 'package:sunkei/mvp_priority/notification/message_template.dart';
import 'package:sunkei/mvp_priority/entities/sequence.dart';

final secureStoreProvider = Provider<SecureStore>((_) => InMemorySecureStore());

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) => InMemoryNotificationRepository(ref.read(secureStoreProvider)));

final timerCollectionProvider = Provider<TimerCollection>((_) => InMemoryTimerCollection());

final slackNotifierProvider = Provider((_) => SlackNotifier());
final localNotifierProvider = Provider((_) => LocalNotifier());

final notificationCoordinatorProvider = Provider<NotificationCoordinator>((ref) => NotificationCoordinator(slackNotifier: ref.read(slackNotifierProvider), localNotifier: ref.read(localNotifierProvider)));

// Placeholder providers. We'll connect these to the domain adapters later.
final appTitleProvider = Provider<String>((_) => 'Sunkei');

final domainAdapterProvider = Provider<DomainAdapter>((ref) => DomainAdapter(
			collection: ref.read(timerCollectionProvider),
			notificationRepository: ref.read(notificationRepositoryProvider),
			secureStore: ref.read(secureStoreProvider),
		));

// Templates state
final templatesProvider = StateNotifierProvider<TemplatesNotifier, List<MessageTemplate>>((ref) => TemplatesNotifier());

final uuidProvider = Provider((_) => const Uuid());

final sequencesProvider = Provider<List<Sequence>>((_) => [
			Sequence(
				id: 'seq_pomodoro',
				label: 'Pomodoro (25/5)',
				steps: [
					SequenceStep(type: 'work', durationMinutes: 25),
					SequenceStep(type: 'break', durationMinutes: 5),
				],
			),
			Sequence(
				id: 'seq_focus',
				label: 'Focus Long (50/10)',
				steps: [
					SequenceStep(type: 'work', durationMinutes: 50),
					SequenceStep(type: 'break', durationMinutes: 10),
				],
			),
		]);
