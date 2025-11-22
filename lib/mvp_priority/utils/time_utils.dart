class TimeUtils {
  static int minutesToSeconds(int minutes) => minutes * 60;

  static String formatMmSs(int totalSeconds) {
    if (totalSeconds < 0) totalSeconds = 0;
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    final mm = minutes.toString().padLeft(2, '0');
    final ss = seconds.toString().padLeft(2, '0');
    return '$mm:$ss';
  }

  /// Compute remaining seconds from startTime and durationMinutes.
  /// If now < startTime, returns full duration in seconds.
  static int remainingSecondsFromStart(int durationMinutes, DateTime startTime, DateTime now) {
    final total = minutesToSeconds(durationMinutes);
    final elapsed = now.difference(startTime).inSeconds;
    if (elapsed < 0) return total;
    final rem = total - elapsed;
    return rem < 0 ? 0 : rem;
  }
}
