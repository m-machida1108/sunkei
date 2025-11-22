import 'package:test/test.dart';
import 'package:sunkei/mvp_priority/entities/timer_preset.dart';
import 'package:sunkei/mvp_priority/repositories/timer_collection.dart';

void main() {
  group('InMemoryTimerCollection', () {
    test('add/list/remove basic flow', () {
      final c = InMemoryTimerCollection(maxPresets: 5);
      final p1 = TimerPreset(id: 'p1', durationMinutes: 10, label: 'A');
      final p2 = TimerPreset(id: 'p2', durationMinutes: 5, label: 'B');

      c.addPreset(p1);
      c.addPreset(p2);

      final list = c.listPresets();
      expect(list.length, equals(2));
      expect(list.map((p) => p.id).toList(), containsAll(['p1', 'p2']));

      c.removePreset('p1');
      expect(c.listPresets().any((p) => p.id == 'p1'), isFalse);
    });

    test('enforces maxPresets', () {
      final c = InMemoryTimerCollection(maxPresets: 2);
      c.addPreset(TimerPreset(id: 'a', durationMinutes: 1));
      c.addPreset(TimerPreset(id: 'b', durationMinutes: 1));
      expect(() => c.addPreset(TimerPreset(id: 'c', durationMinutes: 1)), throwsStateError);
    });

    test('duplicate id without overwrite throws, with overwrite replaces', () {
      final c = InMemoryTimerCollection(maxPresets: 5);
      c.addPreset(TimerPreset(id: 'dup', durationMinutes: 10, label: 'old'));
      expect(() => c.addPreset(TimerPreset(id: 'dup', durationMinutes: 5)), throwsArgumentError);
      c.addPreset(TimerPreset(id: 'dup', durationMinutes: 5, label: 'new'), overwrite: true);
      final p = c.listPresets().firstWhere((p) => p.id == 'dup');
      expect(p.durationMinutes, equals(5));
      expect(p.label, equals('new'));
    });
  });
}
