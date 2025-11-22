import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../state/providers.dart';
import 'run_timer_screen.dart';

class PresetsScreen extends ConsumerStatefulWidget {
  const PresetsScreen({super.key});

  @override
  ConsumerState<PresetsScreen> createState() => _PresetsScreenState();
}

class _PresetsScreenState extends ConsumerState<PresetsScreen> {
  void _reload() => setState(() {});

  Future<void> _confirmDelete(String id) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete preset'),
        content: const Text('Are you sure you want to delete this preset?'),
        actions: [
          TextButton(onPressed: () => Navigator.of(c).pop(false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.of(c).pop(true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok == true) {
      final adapter = ref.read(domainAdapterProvider);
      adapter.removePreset(id);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Preset deleted')));
      _reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    final adapter = ref.read(domainAdapterProvider);
    final presets = adapter.listPresets();
    return Scaffold(
      appBar: AppBar(title: const Text('Presets')),
      body: presets.isEmpty
          ? const Center(child: Text('No presets saved'))
          : ListView.separated(
              itemCount: presets.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final p = presets[index];
                final label = p.label ?? 'Preset';
                return ListTile(
                  title: Text(label),
                  subtitle: Text('${p.durationMinutes} minutes'),
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    IconButton(
                      icon: const Icon(Icons.play_arrow),
                      onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => RunTimerScreen(durationMinutes: p.durationMinutes, label: p.label))),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete),
                      onPressed: () => _confirmDelete(p.id),
                    ),
                  ]),
                );
              },
            ),
    );
  }
}
