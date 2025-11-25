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

  Map<String, dynamic> toJson() => {
        'type': type,
        'durationMinutes': durationMinutes,
        'label': label,
        'messageTemplateId': messageTemplateId,
      };

  factory SequenceStep.fromJson(Map<String, dynamic> json) => SequenceStep(
        type: json['type'] as String,
        durationMinutes: json['durationMinutes'] as int,
        label: json['label'] as String?,
        messageTemplateId: json['messageTemplateId'] as String?,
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

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'steps': steps.map((s) => s.toJson()).toList(),
        'createdAt': createdAt.toIso8601String(),
      };

  factory Sequence.fromJson(Map<String, dynamic> json) => Sequence(
        id: json['id'] as String,
        label: json['label'] as String,
        steps: (json['steps'] as List).map((s) => SequenceStep.fromJson(s as Map<String, dynamic>)).toList(),
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
}
