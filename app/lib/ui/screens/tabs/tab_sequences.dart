import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../state/providers.dart';
import '../sequence_runner_screen.dart';
import '../tabs/settings/sequences.dart';

/// 「計る」タブ：シーケンス一覧・実行画面
class SequencesTab extends ConsumerStatefulWidget {
  const SequencesTab({super.key});

  @override
  ConsumerState<SequencesTab> createState() => _SequencesTabState();
}

class _SequencesTabState extends ConsumerState<SequencesTab> {
  void _reload() => setState(() {});

  Future<void> _confirmDelete(String id, String label) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('削除確認'),
        content: Text('$label を削除しますか?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('キャンセル'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('削除'),
          ),
        ],
      ),
    );
    
    if (confirm == true) {
      final adapter = ref.read(domainAdapterProvider);
      adapter.removeSequence(id);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('シーケンスを削除しました')),
      );
      _reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    final adapter = ref.read(domainAdapterProvider);
    final sequences = adapter.listSequences();

    return Scaffold(
      appBar: AppBar(title: const Text('シーケンス')),
      body: sequences.isEmpty
          ? const Center(child: Text('シーケンスがありません'))
          : ListView.builder(
              itemCount: sequences.length,
              itemBuilder: (ctx, i) {
                final seq = sequences[i];
                return ListTile(
                  title: Text(seq.label),
                  subtitle: Text('${seq.steps.length} ステップ'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.play_arrow),
                        onPressed: () {
                          Navigator.of(context).push(MaterialPageRoute(
                            builder: (_) => SequenceRunnerScreen(sequence: seq),
                          ));
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.edit),
                        onPressed: () async {
                          await Navigator.of(context).push(MaterialPageRoute(
                            builder: (_) => EditSequenceScreen(sequence: seq),
                          ));
                          _reload();
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete),
                        onPressed: () => _confirmDelete(seq.id, seq.label),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
