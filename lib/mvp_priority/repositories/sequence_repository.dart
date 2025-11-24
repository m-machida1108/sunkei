import '../entities/sequence.dart';

abstract class SequenceRepository {
  List<Sequence> list();
  Sequence? find(String id);
  void add(Sequence sequence);
  void update(Sequence sequence);
  void remove(String id);
}

class InMemorySequenceRepository implements SequenceRepository {
  final Map<String, Sequence> _sequences = {};

  @override
  List<Sequence> list() => _sequences.values.toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  @override
  Sequence? find(String id) => _sequences[id];

  @override
  void add(Sequence sequence) {
    if (_sequences.containsKey(sequence.id)) {
      throw ArgumentError('Sequence with id ${sequence.id} already exists');
    }
    _sequences[sequence.id] = sequence;
  }

  @override
  void update(Sequence sequence) {
    if (!_sequences.containsKey(sequence.id)) {
      throw ArgumentError('Sequence with id ${sequence.id} does not exist');
    }
    _sequences[sequence.id] = sequence;
  }

  @override
  void remove(String id) {
    if (!_sequences.containsKey(id)) {
      throw ArgumentError('Sequence with id $id does not exist');
    }
    _sequences.remove(id);
  }
}
