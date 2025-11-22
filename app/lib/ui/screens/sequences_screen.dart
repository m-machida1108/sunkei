import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../state/providers.dart';
import 'sequence_runner_screen.dart';

class SequencesScreen extends ConsumerWidget {
  const SequencesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sequences = ref.read(sequencesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Sequences')),
      body: sequences.isEmpty
          ? const Center(child: Text('No sequences defined'))
          : ListView.separated(
              itemCount: sequences.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final s = sequences[i];
                return ListTile(
                  title: Text(s.label),
                  subtitle: Text('${s.steps.map((st) => '${st.type}:${st.durationMinutes}m').join(', ')}'),
                  trailing: ElevatedButton(
                    onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => SequenceRunnerScreen(sequence: s))),
                    child: const Text('Start'),
                  ),
                );
              },
            ),
    );
  }
}
