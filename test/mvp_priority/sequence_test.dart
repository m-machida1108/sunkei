import 'package:test/test.dart';
import 'package:sunkei/mvp_priority/entities/sequence.dart';

void main() {
  group('Sequence', () {
    test('start/next/stop flow', () {
      final steps = [SequenceStep(type: 'work', durationMinutes: 1), SequenceStep(type: 'break', durationMinutes: 1)];
      final s = Sequence(id: 'seq1', label: 's', steps: steps);
      expect(s.running, isFalse);
      s.start();
      expect(s.running, isTrue);
      expect(s.currentIndex, equals(0));
      expect(s.currentStep?.type, equals('work'));
      s.next();
      expect(s.currentIndex, equals(1));
      expect(s.currentStep?.type, equals('break'));
      s.next();
      expect(s.running, isFalse);
    });

    test('empty steps throws', () {
      expect(() => Sequence(id: 'x', label: 'x', steps: []), throwsArgumentError);
    });
  });
}
