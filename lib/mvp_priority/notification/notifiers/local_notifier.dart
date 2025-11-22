import '../notification_service.dart';

class LocalNotifier implements NotificationService {
  LocalNotifier();

  @override
  Future<bool> send(NotificationRequest request) async {
    // Minimal implementation: local notifications are assumed to succeed.
    // Real implementation would call platform APIs.
    return Future.value(true);
  }
}
