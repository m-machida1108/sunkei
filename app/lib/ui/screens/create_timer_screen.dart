import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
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
    final id = const Uuid().v4();
    final preset = TimerPreset(id: id, durationMinutes: minutes, label: label);
    try {
      final adapter = ref.read(domainAdapterProvider);
      adapter.addPreset(preset);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Preset saved')));
      Navigator.of(context).pop();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to save preset: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create Timer Preset')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _labelController,
                decoration: const InputDecoration(labelText: 'Label (optional)'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _minutesController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Duration (minutes, 1-60)'),
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Enter minutes';
                  final n = int.tryParse(v);
                  if (n == null) return 'Enter a number';
                  if (n < 1 || n > 60) return 'Must be between 1 and 60';
                  return null;
                },
              ),
              const SizedBox(height: 20),
              ElevatedButton(onPressed: _savePreset, child: const Text('Save')),
            ],
          ),
        ),
      ),
    );
  }
}
