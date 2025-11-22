import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../state/providers.dart';

class RunTimerScreen extends ConsumerStatefulWidget {
  final int durationMinutes;
  final String? label;

  const RunTimerScreen({super.key, required this.durationMinutes, this.label});

  @override
  ConsumerState<RunTimerScreen> createState() => _RunTimerScreenState();
}

class _RunTimerScreenState extends ConsumerState<RunTimerScreen> {
  Timer? _ticker;
  late int _remainingSeconds;
  late int _totalSeconds;
  bool _running = false;

  @override
  void initState() {
    super.initState();
    _totalSeconds = widget.durationMinutes * 60;
    _remainingSeconds = _totalSeconds;
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _start() {
    if (_running) return;
    setState(() => _running = true);
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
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
  }

  Future<void> _tick() async {
    if (_remainingSeconds <= 0) return;
    setState(() => _remainingSeconds -= 1);
    if (_remainingSeconds <= 0) {
      _ticker?.cancel();
      setState(() => _running = false);
      await _onFinished();
    }
  }

  String _format(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> _onFinished() async {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Timer finished')));
    final adapter = ref.read(domainAdapterProvider);
    final event = {'label': widget.label ?? '', 'duration': widget.durationMinutes};
    try {
      final results = await adapter.notifyForTimerEvent(event);
      final ok = results.values.any((v) => v == true);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Notifications sent: ${results.toString()}')));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Notification failed: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final progress = _totalSeconds == 0 ? 0.0 : 1.0 - (_remainingSeconds / _totalSeconds);
    return Scaffold(
      appBar: AppBar(title: Text('Run Timer: ${widget.label ?? ''}')),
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
                  ElevatedButton(onPressed: _start, child: const Text('Start'))
                else if (_running)
                  ElevatedButton(onPressed: _pause, child: const Text('Pause'))
                else if (!_running && _remainingSeconds > 0)
                  ElevatedButton(onPressed: _resume, child: const Text('Resume')),
                const SizedBox(width: 12),
                ElevatedButton(onPressed: _stop, child: const Text('Stop')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
