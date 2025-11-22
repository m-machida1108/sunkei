enum TimerState { stopped, running, paused }

class Timer {
  final String id;
  String? label;
  final int durationMinutes;
  int remainingSeconds;
  TimerState state;
  final DateTime createdAt;

  Timer({
    required this.id,
    required this.durationMinutes,
    this.label,
    DateTime? createdAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        remainingSeconds = durationMinutes * 60,
        state = TimerState.stopped {
    _validate();
  }

  void _validate() {
    if (durationMinutes < 1 || durationMinutes > 60) {
      throw ArgumentError.value(durationMinutes, 'durationMinutes', 'must be between 1 and 60');
    }
  }

  void start() {
    if (state == TimerState.running) return;
    remainingSeconds = durationMinutes * 60;
    state = TimerState.running;
  }

  void pause() {
    if (state != TimerState.running) return;
    state = TimerState.paused;
  }

  void resume() {
    if (state != TimerState.paused) return;
    state = TimerState.running;
  }

  void stop() {
    state = TimerState.stopped;
    remainingSeconds = 0;
  }

  /// Decrease remainingSeconds by elapsedSeconds (only when running).
  /// Negative or zero elapsedSeconds are ignored.
  void tick(int elapsedSeconds) {
    if (elapsedSeconds <= 0) return;
    if (state != TimerState.running) return;
    remainingSeconds -= elapsedSeconds;
    if (remainingSeconds <= 0) {
      remainingSeconds = 0;
      stop();
    }
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'label': label,
        'durationMinutes': durationMinutes,
        'remainingSeconds': remainingSeconds,
        'state': state.toString(),
        'createdAt': createdAt.toIso8601String(),
      };
}
