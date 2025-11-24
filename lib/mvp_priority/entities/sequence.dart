class SequenceStep {
  final String type; // 'work' | 'break'
  final int durationMinutes;
  final String? label;
  final String? messageTemplateId;

  SequenceStep({
    required this.type,
    required this.durationMinutes,
    this.label,
    this.messageTemplateId,
  }) {
    if (durationMinutes < 1 || durationMinutes > 60) {
      throw ArgumentError.value(durationMinutes, 'durationMinutes', 'must be 1..60');
    }
  }

  Map<String, dynamic> toMap() => {
        'type': type,
        'durationMinutes': durationMinutes,
        'label': label,
        'messageTemplateId': messageTemplateId,
      };

  factory SequenceStep.fromMap(Map<String, dynamic> map) => SequenceStep(
        type: map['type'] as String,
        durationMinutes: map['durationMinutes'] as int,
        label: map['label'] as String?,
        messageTemplateId: map['messageTemplateId'] as String?,
      );
}

class Sequence {
  final String id;
  final String label;
  final List<SequenceStep> steps;
  final DateTime createdAt;
  int _current = -1;
  bool get running => _current >= 0 && _current < steps.length;

  Sequence({
    required this.id,
    required this.label,
    required this.steps,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now() {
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

  Map<String, dynamic> toMap() => {
        'id': id,
        'label': label,
        'steps': steps.map((s) => s.toMap()).toList(),
        'createdAt': createdAt.toIso8601String(),
      };

  factory Sequence.fromMap(Map<String, dynamic> map) => Sequence(
        id: map['id'] as String,
        label: map['label'] as String,
        steps: (map['steps'] as List).map((s) => SequenceStep.fromMap(s as Map<String, dynamic>)).toList(),
        createdAt: DateTime.parse(map['createdAt'] as String),
      );
}
