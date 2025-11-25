import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sunkei/mvp_priority/notification/message_template.dart';
import '../state/providers.dart';
import '../services/notification_service.dart';
import '../services/slack_retry_service.dart';
import '../services/background_slack_service.dart';

class RunTimerScreen extends ConsumerStatefulWidget {
  final int durationMinutes;
  final String? label;
  final String? messageTemplateId;

  const RunTimerScreen({super.key, required this.durationMinutes, this.label, this.messageTemplateId});

  @override
  ConsumerState<RunTimerScreen> createState() => _RunTimerScreenState();
}

class _RunTimerScreenState extends ConsumerState<RunTimerScreen> with WidgetsBindingObserver {
  Timer? _ticker;
  late int _remainingSeconds;
  late int _totalSeconds;
  bool _running = false;
  int? _scheduledNotificationId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _totalSeconds = widget.durationMinutes * 60;
    _remainingSeconds = _totalSeconds;
    _restoreIfScheduled();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      // On resume, attempt to restore scheduled timer and flush pending Slack
      _restoreIfScheduled();
      _tryFlushPendingSlack();
    }
  }

  void _start() {
    if (_running) return;
    setState(() => _running = true);
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    _scheduleForBackground();
  }

  void _pause() {
    _ticker?.cancel();
    setState(() => _running = false);
  }

  void _resume() {
    if (_running) return;
    setState(() => _running = true);
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _stop() {
    _ticker?.cancel();
    setState(() {
      _running = false;
      _remainingSeconds = _totalSeconds;
    });
    _clearScheduled();
  }

  void _tick() {
    if (_remainingSeconds <= 0) return;
    setState(() => _remainingSeconds -= 1);
    if (_remainingSeconds <= 0) {
      _ticker?.cancel();
      setState(() => _running = false);
      _onFinished();
    }
  }

  String _format(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> _onFinished() async {
    // Cancel background notification before sending foreground notification
    await _cancelBackgroundNotification();
    
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('タイマーが終了しました')));

    final adapter = ref.read(domainAdapterProvider);
    final event = {'label': widget.label ?? '', 'duration': widget.durationMinutes};
    bool slackOk = true;
    try {
      final tmpl = _resolveTemplateById(widget.messageTemplateId);
      final results = await adapter.notifyForTimerEvent(event, template: tmpl);
      slackOk = results['slack'] == true || !results.containsKey('slack');
      if (slackOk) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('通知を送信しました')));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Slack 送信に失敗しました。後で再試行します')));
      }
    } catch (e) {
      slackOk = false;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('通知の送信に失敗しました: $e')));
    }

    final prefs = await SharedPreferences.getInstance();
    if (!slackOk) {
      // Persist pending for retry on resume
      final stored = {'event': event, 'template': _templateJson(widget.messageTemplateId), 'attempts': 0, 'nextAttemptAt': null};
      await prefs.setString('sunkei_pending_slack', jsonEncode(stored));
      // Clear running/notification but keep pending
      await _clearScheduled(keepPending: true);
    } else {
      await _clearScheduled();
    }
  }

  Future<void> _scheduleForBackground() async {
    final prefs = await SharedPreferences.getInstance();
    final end = DateTime.now().add(Duration(seconds: _remainingSeconds));
    await prefs.setInt('sunkei_running_end', end.millisecondsSinceEpoch);
    final event = {'label': widget.label ?? '', 'duration': widget.durationMinutes};
    final stored = {'event': event, 'template': _templateJson(widget.messageTemplateId), 'attempts': 0, 'nextAttemptAt': null};
    await prefs.setString('sunkei_pending_slack', jsonEncode(stored));

    // init notification plugin if needed
    await NotificationService.instance.init();
    final id = DateTime.now().millisecondsSinceEpoch.remainder(1 << 31);
    _scheduledNotificationId = id;
    await prefs.setInt('sunkei_notification_id', id);
    await NotificationService.instance.scheduleNotification(
      id: id,
      title: 'タイマー終了',
      body: widget.label ?? 'タイマーが終了しました',
      scheduledDate: end,
    );
    
    // Schedule background Slack notification (Android only)
    final adapter = ref.read(domainAdapterProvider);
    final webhook = await adapter.loadSlackWebhook('default');
    if (webhook != null) {
      final tmpl = _resolveTemplateById(widget.messageTemplateId);
      final eventForTemplate = {'label': widget.label ?? '', 'duration': widget.durationMinutes.toString()};
      final message = tmpl?.render(eventForTemplate) ?? '${widget.label ?? "タイマー"}が終了しました (${widget.durationMinutes}分)';
      
      await BackgroundSlackService.scheduleSlackNotification(
        scheduledTime: end,
        webhookUrl: webhook.url,
        message: message,
        notificationId: id,
      );
    }
  }

  Future<void> _cancelBackgroundNotification() async {
    final prefs = await SharedPreferences.getInstance();
    final storedId = prefs.getInt('sunkei_notification_id') ?? _scheduledNotificationId;
    if (storedId != null) {
      // Remove from SharedPreferences to signal WorkManager to skip
      await prefs.remove('sunkei_notification_id');
      await BackgroundSlackService.cancelSlackNotification(storedId);
    }
  }

  Future<void> _clearScheduled({bool keepPending = false}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('sunkei_running_end');
    if (!keepPending) {
      await prefs.remove('sunkei_pending_slack');
    }
    final storedId = prefs.getInt('sunkei_notification_id');
    if (storedId != null) {
      try {
        await NotificationService.instance.cancel(storedId);
      } catch (_) {}
      await prefs.remove('sunkei_notification_id');
      if (_scheduledNotificationId == storedId) _scheduledNotificationId = null;
      return;
    }
    if (_scheduledNotificationId != null) {
      try {
        await NotificationService.instance.cancel(_scheduledNotificationId!);
      } catch (_) {}
      _scheduledNotificationId = null;
    }
  }

  Future<void> _restoreIfScheduled() async {
    final prefs = await SharedPreferences.getInstance();
    final endMs = prefs.getInt('sunkei_running_end');
    final storedId = prefs.getInt('sunkei_notification_id');
    if (storedId != null) {
      _scheduledNotificationId = storedId;
    }
    if (endMs != null) {
      final end = DateTime.fromMillisecondsSinceEpoch(endMs);
      final now = DateTime.now();
      if (end.isAfter(now)) {
        setState(() {
          _running = true;
          _remainingSeconds = end.difference(now).inSeconds;
        });
        _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
      } else {
        // Timer expired while app was not running — attempt pending slack
        final pending = prefs.getString('sunkei_pending_slack');
        if (pending != null) {
          try {
            final adapter = ref.read(domainAdapterProvider);
            final stored = Map<String, dynamic>.from(jsonDecode(pending));
            final event = Map<String, dynamic>.from(stored['event']);
            final tmpl = _templateFromStored(stored['template']);
            await adapter.notifyForTimerEvent(event, template: tmpl);
          } catch (_) {}
          await _clearScheduled();
        }
      }
    }
  }

  Future<void> _tryFlushPendingSlack() async {
    // Delegate retry logic to SlackRetryService using the domain adapter from providers
    try {
      final adapter = ref.read(domainAdapterProvider);
      await SlackRetryService.flushWithAdapter(adapter, resolveTemplate: _templateFromStored);
    } catch (_) {}
  }

  Map<String, dynamic>? _templateJson(String? id) {
    if (id == null) return null;
    final templates = ref.read(templatesProvider);
    final found = templates.where((t) => t.id == id).toList();
    if (found.isEmpty) return null;
    return {'id': id, 'template': found.first.template};
  }

  MessageTemplate? _resolveTemplateById(String? id) {
    if (id == null) return null;
    final templates = ref.read(templatesProvider);
    final found = templates.where((t) => t.id == id).toList();
    if (found.isEmpty) return null;
    return found.first;
  }

  MessageTemplate? _templateFromStored(dynamic raw) {
    if (raw is Map<String, dynamic>) {
      final id = raw['id']?.toString();
      final txt = raw['template']?.toString();
      if (id != null && txt != null) {
        return MessageTemplate(id: id, template: txt);
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    // progress should represent remaining proportion (remaining / total)
    final progress = _totalSeconds == 0 ? 0.0 : (_remainingSeconds / _totalSeconds);
    return Scaffold(
      appBar: AppBar(title: Text('タイマー実行: ${widget.label ?? ''}')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 24),
            Text(_format(_remainingSeconds), style: Theme.of(context).textTheme.displayMedium),
            const SizedBox(height: 16),
            LinearProgressIndicator(value: progress),
            const SizedBox(height: 32),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (!_running && _remainingSeconds == _totalSeconds)
                  ElevatedButton(onPressed: _start, child: const Text('開始'))
                else if (_running)
                  ElevatedButton(onPressed: _pause, child: const Text('一時停止'))
                else if (!_running && _remainingSeconds > 0)
                  ElevatedButton(onPressed: _resume, child: const Text('再開')),
                const SizedBox(width: 12),
                ElevatedButton(onPressed: _stop, child: const Text('停止')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
