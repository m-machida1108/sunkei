class NotificationRequest {
  final String channel; // 'slack' or 'local'
  final String title;
  final String body;
  final Map<String, dynamic>? meta;

  NotificationRequest({
    required this.channel,
    required this.title,
    required this.body,
    this.meta,
  });
}

abstract class NotificationService {
  /// Sends a notification request. Returns true on success.
  Future<bool> send(NotificationRequest request);
}
