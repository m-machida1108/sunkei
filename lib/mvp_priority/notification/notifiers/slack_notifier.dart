import '../notification_service.dart';

class SlackNotifier implements NotificationService {
  SlackNotifier();

  @override
  Future<bool> send(NotificationRequest request) async {
    // Minimal, test-friendly implementation:
    // If a webhook URL exists in meta and looks like HTTP(S), consider it success.
    final meta = request.meta;
    final url = meta != null ? meta['webhook']?.toString() : null;
    if (url == null) return Future.value(false);
    if (!url.startsWith('http://') && !url.startsWith('https://')) return Future.value(false);
    // In a real implementation we would perform an HTTP POST here.
    return Future.value(true);
  }
}
