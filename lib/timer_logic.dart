class TimerLogic {
  /// totalDuration: the configured timer duration (minutes)
  /// startTime: when the timer started
  /// now: current time
  /// Returns remaining seconds (>= 0). If now is before startTime, returns totalDuration in seconds.
  static int remainingSeconds(int totalMinutes, DateTime startTime, DateTime now) {
    final totalSeconds = totalMinutes * 60;
    final elapsed = now.difference(startTime).inSeconds;
    if (elapsed < 0) return totalSeconds;
    final rem = totalSeconds - elapsed;
    return rem < 0 ? 0 : rem;
  }
}
