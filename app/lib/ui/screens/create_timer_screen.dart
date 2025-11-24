import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../state/providers.dart';
import 'package:sunkei/mvp_priority/entities/timer_preset.dart';

class CreateTimerScreen extends ConsumerStatefulWidget {
  const CreateTimerScreen({super.key});

  @override
  ConsumerState<CreateTimerScreen> createState() => _CreateTimerScreenState();
}

class _CreateTimerScreenState extends ConsumerState<CreateTimerScreen> {
  final _formKey = GlobalKey<FormState>();
  final _minutesController = TextEditingController();
  final _labelController = TextEditingController();

  @override
  void dispose() {
    _minutesController.dispose();
    _labelController.dispose();
    super.dispose();
  }

  void _savePreset() {
    if (!_formKey.currentState!.validate()) return;
    final minutes = int.parse(_minutesController.text);
    final label = _labelController.text.isEmpty ? null : _labelController.text;
    final id = ref.read(uuidProvider).v4();
    final preset = TimerPreset(id: id, durationMinutes: minutes, label: label);
    final adapter = ref.read(domainAdapterProvider);
    adapter.addPreset(preset);
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('プリセットを保存しました')));
    // If this screen was pushed onto the Navigator, pop it. If it's a tab host, just clear the form.
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _minutesController.clear();
        _labelController.clear();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('プリセットを作成')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _minutesController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: '分単位（例: 25）'),
                validator: (v) => (v == null || v.isEmpty) ? '分数を入力してください' : null,
              ),
              TextFormField(
                controller: _labelController,
                decoration: const InputDecoration(labelText: 'ラベル（任意）'),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  ElevatedButton(onPressed: () => Navigator.of(context).pop(), child: const Text('キャンセル')),
                  const SizedBox(width: 12),
                  ElevatedButton(onPressed: _savePreset, child: const Text('保存')),
                ],
              )
            ],
          ),
        ),
      ),
    );
  }
}
