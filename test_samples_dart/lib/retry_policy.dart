import 'dart:math';

class RetryPolicy {
  final int maxAttempts;
  final Duration baseDelay;
  final double jitterFactor; // 0..1

  RetryPolicy({this.maxAttempts = 5, Duration? baseDelay, this.jitterFactor = 0.2})
      : baseDelay = baseDelay ?? const Duration(seconds: 2);

  /// Returns delay for the given attempt (1-based). If attempt > maxAttempts, returns null.
  Duration? nextDelay(int attempt) {
    if (attempt <= 0) return null;
    if (attempt > maxAttempts) return null;
    // exponential backoff: base * 2^(attempt-1)
    final multiplier = 1 << (attempt - 1);
    final baseMillis = baseDelay.inMilliseconds * multiplier;
    // apply jitter: +/- jitterFactor
    final jitter = (Random(attempt).nextDouble() * jitterFactor); // deterministic per attempt
    final millis = (baseMillis * (1 + jitter)).round();
    return Duration(milliseconds: millis);
  }
}
