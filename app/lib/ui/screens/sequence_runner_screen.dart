import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sunkei/mvp_priority/entities/sequence.dart';
import 'package:sunkei/mvp_priority/notification/message_template.dart';
import '../state/providers.dart';
import '../services/notification_service.dart';
import '../services/background_slack_service.dart';

class SequenceRunnerScreen extends ConsumerStatefulWidget {
  final Sequence sequence;
  const SequenceRunnerScreen({super.key, required this.sequence});

  @override
  ConsumerState<SequenceRunnerScreen> createState() => _SequenceRunnerScreenState();
}

class _SequenceRunnerScreenState extends ConsumerState<SequenceRunnerScreen> {
  Timer? _ticker;
  int _currentIndex = 0;
  late int _remainingSeconds;
  late int _totalSeconds;
  bool _running = false;
  DateTime? _endTime;
  static const _keyRunning = 'sunkei_sequence_running';
  static const _keyNotificationId = 'sunkei_sequence_notification_id';
  int _notificationId = 1002;

  @override
  void initState() {
    super.initState();
    widget.sequence.start();
    _currentIndex = widget.sequence.currentIndex ?? 0;
    final initial = widget.sequence.currentStep;
    if (initial != null) {
      _setStep(initial);
    } else if (widget.sequence.steps.isNotEmpty) {
      // fallback: set to first step
      _setStep(widget.sequence.steps.first);
    } else {
      // no steps: set totals to zero
      _totalSeconds = 0;
      _remainingSeconds = 0;
    }
    _restoreIfScheduled();
  }

  void _setStep(SequenceStep step) {
    _totalSeconds = step.durationMinutes * 60;
    _remainingSeconds = _totalSeconds;
  }

  @override
  void dispose() {
    _ticker?.cancel();
    widget.sequence.stop();
    _cancelNotification();
    super.dispose();
  }

  void _start() {
    if (_running) return;
    setState(() {
      _running = true;
      _endTime = DateTime.now().add(Duration(seconds: _remainingSeconds));
    });
    _scheduleForBackground();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _pause() {
    _ticker?.cancel();
    setState(() => _running = false);
  }

  void _resume() {
    if (_running) return;
    setState(() {
      _running = true;
      _endTime = DateTime.now().add(Duration(seconds: _remainingSeconds));
    });
    _scheduleForBackground();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _stop() {
    _ticker?.cancel();
    _cancelNotification();
    _clearPersistence();
    setState(() {
      _running = false;
      _remainingSeconds = _totalSeconds;
      _endTime = null;
    });
  }

  void _tick() {
    if (_remainingSeconds <= 0) return;
    setState(() => _remainingSeconds -= 1);
    if (_remainingSeconds <= 0) {
      _ticker?.cancel();
      setState(() => _running = false);
      _onStepFinished();
    }
  }

  Future<void> _onStepFinished() async {
    // Cancel background notification before sending foreground notification
    await _cancelBackgroundNotification();
    _cancelNotification();
    
    // Notify for step finish
    final adapter = ref.read(domainAdapterProvider);
    final step = widget.sequence.currentStep;
    if (step != null) {
      final template = step.messageTemplateId != null ? _resolveTemplateById(step.messageTemplateId!) : null;
      final event = {'label': step.label ?? widget.sequence.label, 'duration': step.durationMinutes};
      await adapter.notifyForTimerEvent(event, template: template);
    }

    // Move to next
    widget.sequence.next();
    final next = widget.sequence.currentStep;
    if (next == null) {
      // sequence finished
      _clearPersistence();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('シーケンスが終了しました')));
      }
      return;
    }
    setState(() {
      _currentIndex = widget.sequence.currentIndex!;
      _setStep(next);
    });
    // auto-start next step
    _start();
  }

  String _format(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> _scheduleForBackground() async {
    if (_endTime == null) return;
    final prefs = await SharedPreferences.getInstance();
    final state = jsonEncode({
      'sequenceId': widget.sequence.id,
      'currentIndex': _currentIndex,
      'endTime': _endTime!.millisecondsSinceEpoch,
    });
    await prefs.setString(_keyRunning, state);
    final step = widget.sequence.currentStep;
    final label = step?.label ?? widget.sequence.label;
    await NotificationService.instance.scheduleNotification(
      id: _notificationId,
      title: 'シーケンス完了',
      body: '$label が完了しました',
      scheduledDate: _endTime!,
    );
    await prefs.setInt(_keyNotificationId, _notificationId);
    
    // Schedule background Slack notification (Android only)
    final adapter = ref.read(domainAdapterProvider);
    final webhook = await adapter.loadSlackWebhook('default');
    if (webhook != null) {
      final templateId = step?.messageTemplateId;
      final template = templateId != null ? _resolveTemplateById(templateId) : null;
      final eventData = {'label': label, 'duration': (step?.durationMinutes ?? 0).toString()};
      final message = template?.render(eventData) ?? '$label が完了しました';
      
      await BackgroundSlackService.scheduleSlackNotification(
        scheduledTime: _endTime!,
        webhookUrl: webhook.url,
        message: message,
        notificationId: _notificationId,
      );
    }
  }

  Future<void> _restoreIfScheduled() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString(_keyRunning);
    if (stored == null) return;
    final data = jsonDecode(stored) as Map<String, dynamic>;
    final end = DateTime.fromMillisecondsSinceEpoch(data['endTime'] as int);
    final now = DateTime.now();
    if (end.isBefore(now)) {
      // already finished
      _clearPersistence();
      return;
    }
    final remaining = end.difference(now).inSeconds;
    setState(() {
      _remainingSeconds = remaining;
      _endTime = end;
      _running = true;
    });
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  Future<void> _cancelNotification() async {
    final prefs = await SharedPreferences.getInstance();
    final nid = prefs.getInt(_keyNotificationId);
    if (nid != null) {
      await NotificationService.instance.cancel(nid);
      await prefs.remove(_keyNotificationId);
    }
  }

  Future<void> _cancelBackgroundNotification() async {
    final prefs = await SharedPreferences.getInstance();
    final nid = prefs.getInt(_keyNotificationId);
    if (nid != null) {
      // Remove from SharedPreferences to signal WorkManager to skip
      await prefs.remove(_keyNotificationId);
      await BackgroundSlackService.cancelSlackNotification(nid);
    }
  }

  Future<void> _clearPersistence() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyRunning);
    await prefs.remove(_keyNotificationId);
  }

  MessageTemplate? _resolveTemplateById(String id) {
    final templates = ref.read(templatesProvider);
    try {
      return templates.firstWhere((t) => t.id == id);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final step = widget.sequence.currentStep;
    // Show remaining proportion on the gauge
    final progress = _totalSeconds == 0 ? 0.0 : (_remainingSeconds / _totalSeconds);
    return Scaffold(
      appBar: AppBar(title: Text('シーケンス: ${widget.sequence.label}')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            if (step != null)
              Text('ステップ ${_currentIndex + 1} / ${widget.sequence.steps.length}: ${step.type}', style: Theme.of(context).textTheme.titleLarge)
            else
              Text('現在のステップがありません', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            Text(_format(_remainingSeconds), style: Theme.of(context).textTheme.displayMedium),
            const SizedBox(height: 12),
            LinearProgressIndicator(value: progress),
            const SizedBox(height: 24),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              if (!_running && _remainingSeconds == _totalSeconds)
                ElevatedButton(onPressed: _start, child: const Text('開始'))
              else if (_running)
                ElevatedButton(onPressed: _pause, child: const Text('一時停止'))
              else if (!_running && _remainingSeconds > 0)
                ElevatedButton(onPressed: _resume, child: const Text('再開')),
              const SizedBox(width: 12),
              ElevatedButton(onPressed: _stop, child: const Text('停止')),
            ])
          ],
        ),
      ),
    );
  }
}
