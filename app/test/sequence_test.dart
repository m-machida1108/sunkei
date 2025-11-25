import 'package:flutter_test/flutter_test.dart';
import 'package:sunkei/mvp_priority/entities/sequence.dart';
import 'package:sunkei/mvp_priority/repositories/sequence_repository.dart';

void main() {
  group('Sequence entity', () {
    test('creates sequence with steps', () {
      final seq = Sequence(
        id: 'test-seq',
        label: 'Test Sequence',
        steps: [
          SequenceStep(type: 'work', durationMinutes: 25),
          SequenceStep(type: 'break', durationMinutes: 5),
        ],
      );
      expect(seq.id, 'test-seq');
      expect(seq.label, 'Test Sequence');
      expect(seq.steps.length, 2);
    });

    test('validates steps not empty', () {
      expect(
        () => Sequence(id: 'empty', label: 'Empty', steps: []),
        throwsArgumentError,
      );
    });

    test('serialization works', () {
      final seq = Sequence(
        id: 'seq1',
        label: 'Pomodoro',
        steps: [
          SequenceStep(type: 'work', durationMinutes: 25, label: 'Focus', messageTemplateId: 't1'),
          SequenceStep(type: 'break', durationMinutes: 5),
        ],
      );
      final json = seq.toJson();
      expect(json['id'], 'seq1');
      expect(json['label'], 'Pomodoro');
      expect((json['steps'] as List).length, 2);

      final restored = Sequence.fromJson(json);
      expect(restored.id, seq.id);
      expect(restored.label, seq.label);
      expect(restored.steps.length, seq.steps.length);
      expect(restored.steps[0].label, 'Focus');
      expect(restored.steps[0].messageTemplateId, 't1');
    });
  });

  group('SequenceRepository', () {
    test('adds and lists sequences', () {
      final repo = InMemorySequenceRepository();
      final seq = Sequence(
        id: 'seq1',
        label: 'Test',
        steps: [SequenceStep(type: 'work', durationMinutes: 10)],
      );
      repo.add(seq);
      final list = repo.list();
      expect(list.length, 1);
      expect(list.first.id, 'seq1');
    });

    test('finds sequence by id', () {
      final repo = InMemorySequenceRepository();
      final seq = Sequence(
        id: 'seq2',
        label: 'Find me',
        steps: [SequenceStep(type: 'work', durationMinutes: 15)],
      );
      repo.add(seq);
      final found = repo.find('seq2');
      expect(found, isNotNull);
      expect(found!.label, 'Find me');
    });

    test('removes sequence', () {
      final repo = InMemorySequenceRepository();
      final seq = Sequence(
        id: 'seq3',
        label: 'Remove me',
        steps: [SequenceStep(type: 'work', durationMinutes: 20)],
      );
      repo.add(seq);
      expect(repo.list().length, 1);
      repo.remove('seq3');
      expect(repo.list().isEmpty, true);
    });

    test('updates sequence', () {
      final repo = InMemorySequenceRepository();
      final seq = Sequence(
        id: 'seq4',
        label: 'Old label',
        steps: [SequenceStep(type: 'work', durationMinutes: 5)],
      );
      repo.add(seq);
      final updated = Sequence(
        id: 'seq4',
        label: 'New label',
        steps: [SequenceStep(type: 'work', durationMinutes: 10)],
        createdAt: seq.createdAt,
      );
      repo.update(updated);
      final found = repo.find('seq4');
      expect(found!.label, 'New label');
      expect(found.steps[0].durationMinutes, 10);
    });
  });
}
