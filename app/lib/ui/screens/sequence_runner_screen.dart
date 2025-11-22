import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sunkei/mvp_priority/entities/sequence.dart';
import '../state/providers.dart';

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
  }

  void _setStep(SequenceStep step) {
    _totalSeconds = step.durationMinutes * 60;
    _remainingSeconds = _totalSeconds;
  }

  @override
  void dispose() {
    _ticker?.cancel();
    widget.sequence.stop();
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
      await _onStepFinished();
    }
  }

  Future<void> _onStepFinished() async {
    // Notify for step finish
    final adapter = ref.read(domainAdapterProvider);
    final step = widget.sequence.currentStep;
    if (step != null) {
      final event = {'label': widget.sequence.label, 'duration': step.durationMinutes};
      await adapter.notifyForTimerEvent(event);
    }

    // Move to next
    widget.sequence.next();
    final next = widget.sequence.currentStep;
    if (next == null) {
      // sequence finished
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('シーケンスが終了しました')));
        // Do not auto-pop here so tests can observe the snackbar.
        // Navigation can be handled by the caller if desired.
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
