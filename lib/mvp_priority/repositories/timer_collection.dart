import '../entities/timer_preset.dart';

abstract class TimerCollection {
  int get maxPresets;

  List<TimerPreset> listPresets();

  /// Adds a preset. If a preset with same id exists and [overwrite] is false,
  /// an [ArgumentError] is thrown. If [overwrite] is true, the existing preset
  /// is replaced.
  void addPreset(TimerPreset preset, {bool overwrite = false});

  void removePreset(String presetId);

  /// Load presets from persistent storage. For in-memory implementation this
  /// is a no-op.
  void load();

  /// Save presets to persistent storage. For in-memory implementation this
  /// is a no-op.
  void save();
}

class InMemoryTimerCollection implements TimerCollection {
  final List<TimerPreset> _presets = [];
  @override
  final int maxPresets;

  InMemoryTimerCollection({this.maxPresets = 5});

  @override
  List<TimerPreset> listPresets() => List.unmodifiable(_presets);

  @override
  void addPreset(TimerPreset preset, {bool overwrite = false}) {
    final existingIndex = _presets.indexWhere((p) => p.id == preset.id);
    if (existingIndex != -1) {
      if (overwrite) {
        _presets[existingIndex] = preset;
        return;
      }
      throw ArgumentError.value(preset.id, 'preset.id', 'already exists');
    }
    if (_presets.length >= maxPresets) {
      throw StateError('maxPresets exceeded: $maxPresets');
    }
    _presets.add(preset);
  }

  @override
  void removePreset(String presetId) {
    _presets.removeWhere((p) => p.id == presetId);
  }

  @override
  void load() {
    // In-memory: nothing to load. Placeholder for future persistence.
  }

  @override
  void save() {
    // In-memory: nothing to save. Placeholder for future persistence.
  }
}
