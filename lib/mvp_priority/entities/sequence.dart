class SequenceStep {
  final String type; // 'work' | 'break'
  final int durationMinutes;

  SequenceStep({required this.type, required this.durationMinutes}) {
    if (durationMinutes < 1 || durationMinutes > 60) {
      throw ArgumentError.value(durationMinutes, 'durationMinutes', 'must be 1..60');
    }
  }
}

class Sequence {
  final String id;
  final String label;
  final List<SequenceStep> steps;
  int _current = -1;
  bool get running => _current >= 0 && _current < steps.length;

  Sequence({required this.id, required this.label, required this.steps}) {
    if (steps.isEmpty) throw ArgumentError.value(steps, 'steps', 'must not be empty');
  }

  void start() {
    _current = 0;
  }

  void next() {
    if (!running) return;
    _current++;
    if (_current >= steps.length) {
      stop();
    }
  }

  void stop() {
    _current = -1;
  }

  int? get currentIndex => running ? _current : null;

  SequenceStep? get currentStep => (running && _current < steps.length) ? steps[_current] : null;
}
