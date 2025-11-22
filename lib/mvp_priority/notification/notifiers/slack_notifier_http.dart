import 'dart:convert';
import 'package:http/http.dart' as http;
import '../notification_service.dart';

class SlackNotifierHttp implements NotificationService {
  final http.Client _client;
  SlackNotifierHttp({http.Client? client}) : _client = client ?? http.Client();

  @override
  Future<bool> send(NotificationRequest request) async {
    final meta = request.meta;
    final url = meta != null ? meta['webhook']?.toString() : null;
    if (url == null) return false;
    if (!url.startsWith('http://') && !url.startsWith('https://')) return false;

    try {
      final body = jsonEncode({'text': request.body});
      final resp = await _client.post(Uri.parse(url), headers: {
        'Content-Type': 'application/json',
      }, body: body).timeout(Duration(seconds: 10));
      return resp.statusCode >= 200 && resp.statusCode < 300;
    } catch (_) {
      return false;
    }
  }
}
