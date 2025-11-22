import 'package:test/test.dart';
import 'package:sunkei/mvp_priority/entities/timer.dart';

void main() {
  group('Timer', () {
    test('constructor enforces duration bounds', () {
      expect(() => Timer(id: 't1', durationMinutes: 0), throwsArgumentError);
      expect(() => Timer(id: 't2', durationMinutes: 61), throwsArgumentError);
      // valid
      final t = Timer(id: 't3', durationMinutes: 1);
      expect(t.remainingSeconds, equals(60));
      expect(t.state, equals(TimerState.stopped));
    });

    test('start sets state and remainingSeconds', () {
      final t = Timer(id: 's1', durationMinutes: 2);
      t.start();
      expect(t.state, equals(TimerState.running));
      expect(t.remainingSeconds, equals(2 * 60));
    });

    test('tick decreases remainingSeconds and stops at zero', () {
      final t = Timer(id: 's2', durationMinutes: 1);
      t.start();
      t.tick(30);
      expect(t.remainingSeconds, equals(30));
      expect(t.state, equals(TimerState.running));

      t.tick(40); // goes below zero
      expect(t.remainingSeconds, equals(0));
      expect(t.state, equals(TimerState.stopped));
    });

    test('pause and resume behavior', () {
      final t = Timer(id: 's3', durationMinutes: 1);
      t.start();
      t.pause();
      expect(t.state, equals(TimerState.paused));
      final rem = t.remainingSeconds;
      t.tick(10); // should be ignored while paused
      expect(t.remainingSeconds, equals(rem));
      t.resume();
      expect(t.state, equals(TimerState.running));
    });
  });
}
