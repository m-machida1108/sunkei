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
        title: const Text('プリセットを削除'),
        content: const Text('このプリセットを削除してもよろしいですか？'),
        actions: [
          TextButton(onPressed: () => Navigator.of(c).pop(false), child: const Text('キャンセル')),
          TextButton(onPressed: () => Navigator.of(c).pop(true), child: const Text('削除')),
        ],
      ),
    );
      if (ok == true) {
      final adapter = ref.read(domainAdapterProvider);
      adapter.removePreset(id);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('プリセットを削除しました')));
      _reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    final adapter = ref.read(domainAdapterProvider);
    final presets = adapter.listPresets();
    return Scaffold(
      appBar: AppBar(title: const Text('プリセット')),
      body: presets.isEmpty
          ? const Center(child: Text('保存されたプリセットはありません'))
          : ListView.separated(
              export 'tabs/tab_presets.dart';
              separatorBuilder: (_, __) => const Divider(height: 1),
