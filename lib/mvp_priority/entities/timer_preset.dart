class TimerPreset {
  final String id;
  final String? label;
  final int durationMinutes;
  final DateTime createdAt;
  final String? messageTemplateId;

  TimerPreset({
    required this.id,
    required this.durationMinutes,
    this.label,
    this.messageTemplateId,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now() {
    _validate();
  }

  void _validate() {
    if (durationMinutes < 1 || durationMinutes > 60) {
      throw ArgumentError.value(durationMinutes, 'durationMinutes', 'must be between 1 and 60');
    }
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'label': label,
        'durationMinutes': durationMinutes,
      'messageTemplateId': messageTemplateId,
        'createdAt': createdAt.toIso8601String(),
      };
}
