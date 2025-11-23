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
    export 'tabs/tab_create.dart';
    final preset = TimerPreset(id: id, durationMinutes: minutes, label: label);
