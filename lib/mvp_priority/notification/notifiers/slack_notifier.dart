import '../notification_service.dart';
import 'package:http/http.dart' as http;

/// HTTP-based Slack notifier (Incoming Webhook).
/// Sends JSON payload {"text": request.body}. Returns true on 2xx response.
class SlackNotifier implements NotificationService {
  SlackNotifier();

  @override
  Future<bool> send(NotificationRequest request) async {
    final meta = request.meta;
    final url = meta != null ? meta['webhook']?.toString() : null;
    if (url == null) return false;
    if (!url.startsWith('http://') && !url.startsWith('https://')) return false;
    try {
      final resp = await http.post(Uri.parse(url),
          headers: {'Content-Type': 'application/json'},
          body: '{"text":"${_escape(request.body)}"}');
      return resp.statusCode >= 200 && resp.statusCode < 300;
    } catch (_) {
      return false;
    }
  }

  String _escape(String s) => s.replaceAll('"', '\\"');
}
