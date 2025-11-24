import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'package:sunkei/mvp_priority/entities/sequence.dart';
import '../../../state/providers.dart';
import '../../sequence_runner_screen.dart';

class SequencesScreen extends ConsumerWidget {
  const SequencesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final adapter = ref.read(domainAdapterProvider);
    final sequences = adapter.listSequences();

    return Scaffold(
      appBar: AppBar(title: const Text('シーケンス管理')),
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
                        onPressed: () {
                          Navigator.of(context).push(MaterialPageRoute(
                            builder: (_) => EditSequenceScreen(sequence: seq),
                          ));
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete),
                        onPressed: () async {
                          final confirm = await showDialog<bool>(
                            context: context,
                            builder: (_) => AlertDialog(
                              title: const Text('削除確認'),
                              content: Text('${seq.label} を削除しますか?'),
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
                            if (!context.mounted) return;
                            adapter.removeSequence(seq.id);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('シーケンスを削除しました')),
                            );
                            // Rebuild parent
                            (context as Element).markNeedsBuild();
                          }
                        },
                      ),
                    ],
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => const EditSequenceScreen(),
          ));
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}

class EditSequenceScreen extends ConsumerStatefulWidget {
  final Sequence? sequence;
  const EditSequenceScreen({super.key, this.sequence});

  @override
  ConsumerState<EditSequenceScreen> createState() => _EditSequenceScreenState();
}

class _EditSequenceScreenState extends ConsumerState<EditSequenceScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _labelController;
  late List<_StepData> _steps;

  @override
  void initState() {
    super.initState();
    _labelController = TextEditingController(text: widget.sequence?.label ?? '');
    _steps = widget.sequence?.steps
            .map((s) => _StepData(
                  type: s.type,
                  durationMinutes: s.durationMinutes,
                  label: s.label,
                  messageTemplateId: s.messageTemplateId,
                ))
            .toList() ??
        [_StepData(type: 'work', durationMinutes: 25)];
  }

  @override
  void dispose() {
    _labelController.dispose();
    super.dispose();
  }

  void _addStep() {
    setState(() {
      _steps.add(_StepData(type: 'work', durationMinutes: 5));
    });
  }

  void _removeStep(int index) {
    if (_steps.length <= 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('最低1ステップ必要です')),
      );
      return;
    }
    setState(() => _steps.removeAt(index));
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final label = _labelController.text.trim();
    if (label.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ラベルを入力してください')),
      );
      return;
    }
    final adapter = ref.read(domainAdapterProvider);
    final id = widget.sequence?.id ?? const Uuid().v4();
    final seq = Sequence(
      id: id,
      label: label,
      steps: _steps
          .map((s) => SequenceStep(
                type: s.type,
                durationMinutes: s.durationMinutes,
                label: s.label?.trim().isEmpty == true ? null : s.label?.trim(),
                messageTemplateId: s.messageTemplateId,
              ))
          .toList(),
      createdAt: widget.sequence?.createdAt,
    );
    try {
      if (widget.sequence == null) {
        adapter.addSequence(seq);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('シーケンスを作成しました')),
        );
      } else {
        adapter.updateSequence(seq);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('シーケンスを更新しました')),
        );
      }
      Navigator.of(context).pop();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('保存に失敗しました: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.sequence == null ? 'シーケンス作成' : 'シーケンス編集'),
        actions: [
          IconButton(onPressed: _save, icon: const Icon(Icons.save)),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _labelController,
              decoration: const InputDecoration(labelText: 'ラベル'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'ラベルを入力してください' : null,
            ),
            const SizedBox(height: 12),
            Text('ステップ', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            ..._steps.asMap().entries.map((entry) {
              final i = entry.key;
              final step = entry.value;
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text('ステップ ${i + 1}', style: Theme.of(context).textTheme.titleSmall),
                          const Spacer(),
                          IconButton(
                            icon: const Icon(Icons.delete, size: 20),
                            onPressed: () => _removeStep(i),
                          ),
                        ],
                      ),
                      DropdownButtonFormField<String>(
                        initialValue: step.type,
                        decoration: const InputDecoration(labelText: 'タイプ'),
                        items: const [
                          DropdownMenuItem(value: 'work', child: Text('作業')),
                          DropdownMenuItem(value: 'break', child: Text('休憩')),
                        ],
                        onChanged: (v) => setState(() => step.type = v!),
                      ),
                      TextFormField(
                        initialValue: step.durationMinutes.toString(),
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: '時間（分）'),
                        validator: (v) {
                          if (v == null || v.isEmpty) return '分数を入力してください';
                          final n = int.tryParse(v);
                          if (n == null || n < 1 || n > 60) return '1〜60の範囲で入力してください';
                          return null;
                        },
                        onChanged: (v) {
                          final n = int.tryParse(v);
                          if (n != null) step.durationMinutes = n;
                        },
                      ),
                      TextFormField(
                        initialValue: step.label,
                        decoration: const InputDecoration(labelText: 'ラベル（任意）'),
                        onChanged: (v) => step.label = v,
                      ),
                      _TemplatePicker(
                        selectedId: step.messageTemplateId,
                        onChanged: (id) => setState(() => step.messageTemplateId = id),
                      ),
                    ],
                  ),
                ),
              );
            }),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: _addStep,
              icon: const Icon(Icons.add),
              label: const Text('ステップを追加'),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepData {
  String type;
  int durationMinutes;
  String? label;
  String? messageTemplateId;

  _StepData({
    required this.type,
    required this.durationMinutes,
    this.label,
    this.messageTemplateId,
  });
}

class _TemplatePicker extends ConsumerWidget {
  final String? selectedId;
  final ValueChanged<String?> onChanged;
  const _TemplatePicker({required this.selectedId, required this.onChanged});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final templates = ref.watch(templatesProvider);
    return InputDecorator(
      decoration: const InputDecoration(labelText: 'メッセージテンプレート（任意）'),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String?>(
          isExpanded: true,
          value: selectedId,
          hint: const Text('選択なし'),
          items: [
            const DropdownMenuItem<String?>(value: null, child: Text('選択なし')),
            ...templates.map((t) => DropdownMenuItem<String?>(value: t.id, child: Text(t.template.split('\n').first))).toList(),
          ],
          onChanged: onChanged,
        ),
      ),
    );
  }
}
