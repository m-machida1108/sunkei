import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sunkei/mvp_priority/entities/sequence.dart';

class SequencesNotifier extends StateNotifier<List<Sequence>> {
  static const _key = 'user_sequences';
  
  SequencesNotifier(): super([]) {
    _loadSequences();
  }

  Future<void> _loadSequences() async {
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString(_key);
    if (json != null) {
      try {
        final list = jsonDecode(json) as List;
        state = list.map((e) => Sequence.fromJson(e as Map<String, dynamic>)).toList();
      } catch (e) {
        // Failed to load, use defaults
        state = _defaultSequences();
      }
    } else {
      state = _defaultSequences();
    }
  }

  List<Sequence> _defaultSequences() => [
    Sequence(
      id: 'seq_pomodoro',
      label: 'Pomodoro (25/5)',
      steps: [
        SequenceStep(type: 'work', durationMinutes: 25),
        SequenceStep(type: 'break', durationMinutes: 5),
      ],
    ),
    Sequence(
      id: 'seq_focus',
      label: 'Focus Long (50/10)',
      steps: [
        SequenceStep(type: 'work', durationMinutes: 50),
        SequenceStep(type: 'break', durationMinutes: 10),
      ],
    ),
  ];

  Future<void> _saveSequences() async {
    final prefs = await SharedPreferences.getInstance();
    final json = jsonEncode(state.map((s) => s.toJson()).toList());
    await prefs.setString(_key, json);
  }

  void addSequence(Sequence sequence) {
    state = [...state, sequence];
    _saveSequences();
  }

  void updateSequence(Sequence sequence) {
    state = state.map((s) => s.id == sequence.id ? sequence : s).toList();
    _saveSequences();
  }

  void removeSequence(String id) {
    state = state.where((s) => s.id != id).toList();
    _saveSequences();
  }
}
