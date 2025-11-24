import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:sunkei/mvp_priority/notification/message_template.dart';
import 'package:sunkei/retry_policy.dart';
import 'package:sunkei_app/ui/services/domain_adapter.dart';

/// Service to flush pending Slack notifications stored in SharedPreferences.
class SlackRetryService {
  SlackRetryService._();

  /// Attempt to flush pending Slack entry using the provided [adapter].
  /// Returns true if flushed (sent and cleared), false otherwise.
  static Future<bool> flushWithAdapter(DomainAdapter adapter, {MessageTemplate? Function(dynamic raw)? resolveTemplate}) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('sunkei_pending_slack');
    if (raw == null) return false;

    final Map<String, dynamic> stored = Map<String, dynamic>.from(jsonDecode(raw));
    final Map<String, dynamic> event = Map<String, dynamic>.from(stored['event']);
    final int attempts = (stored['attempts'] ?? 0) as int;
    final int? nextAttemptAtMs = stored['nextAttemptAt'] == null ? null : (stored['nextAttemptAt'] as int);
    final tmpl = resolveTemplate != null ? resolveTemplate(stored['template']) : null;

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    if (nextAttemptAtMs != null && nowMs < nextAttemptAtMs) {
      // Not time yet for next attempt
      return false;
    }

    try {
      await adapter.notifyForTimerEvent(event, template: tmpl);
      // success: clear stored pending and related keys
      await prefs.remove('sunkei_pending_slack');
      await prefs.remove('sunkei_notification_id');
      await prefs.remove('sunkei_running_end');
      return true;
    } catch (_) {
      // failed: increment attempts and set nextAttemptAt using RetryPolicy
      final rp = RetryPolicy();
      final nextAttempt = rp.nextDelay(attempts + 1);
      final int nextMs = nextAttempt != null ? DateTime.now().add(nextAttempt).millisecondsSinceEpoch : DateTime.now().add(const Duration(days: 3650)).millisecondsSinceEpoch;
      final updated = {'event': event, 'attempts': attempts + 1, 'nextAttemptAt': nextMs};
      await prefs.setString('sunkei_pending_slack', jsonEncode(updated));
      return false;
    }
  }

  /// Convenience: takes a Riverpod [ref] and uses the registered DomainAdapter.
  // Note: prefer calling flushWithAdapter with a DomainAdapter instance.
}
