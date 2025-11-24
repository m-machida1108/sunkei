import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../state/providers.dart';
import 'package:sunkei/mvp_priority/entities/timer_preset.dart';
// MessageTemplate is used via provider; explicit import not required here.

class CreateTimerScreen extends ConsumerStatefulWidget {
	final VoidCallback? onPresetSaved;
	const CreateTimerScreen({super.key, this.onPresetSaved});

	@override
	ConsumerState<CreateTimerScreen> createState() => _CreateTimerScreenState();
}

class _CreateTimerScreenState extends ConsumerState<CreateTimerScreen> {
	final _formKey = GlobalKey<FormState>();
	final _minutesController = TextEditingController();
	final _labelController = TextEditingController();
	String? _selectedTemplateId;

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
		final preset = TimerPreset(id: id, durationMinutes: minutes, label: label, messageTemplateId: _selectedTemplateId);
		try {
			final adapter = ref.read(domainAdapterProvider);
			adapter.addPreset(preset);
			ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('プリセットを保存しました')));
			if (Navigator.of(context).canPop()) {
				Navigator.of(context).pop();
			} else {
				// Switch to presets tab via callback and clear form.
				widget.onPresetSaved?.call();
				setState(() {
					_minutesController.clear();
					_labelController.clear();
				});
			}
		} catch (e) {
			ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('プリセットの保存に失敗しました: $e')));
		}
	}

	@override
	Widget build(BuildContext context) {
		return Scaffold(
			appBar: AppBar(title: const Text('タイマープリセット作成')),
			body: Padding(
				padding: const EdgeInsets.all(16.0),
				child: Form(
					key: _formKey,
					child: SingleChildScrollView(
						child: Column(
							crossAxisAlignment: CrossAxisAlignment.stretch,
							children: [
								TextFormField(
									controller: _labelController,
									decoration: const InputDecoration(labelText: 'ラベル（任意）'),
								),
								const SizedBox(height: 12),
								TextFormField(
									controller: _minutesController,
									keyboardType: TextInputType.number,
									decoration: const InputDecoration(labelText: '時間（分、1〜60）'),
									validator: (v) {
										if (v == null || v.isEmpty) return '分数を入力してください';
										final n = int.tryParse(v);
										if (n == null) return '数字を入力してください';
										if (n < 1 || n > 60) return '1〜60 の間で指定してください';
										return null;
									},
								),
								const SizedBox(height: 12),
								_TemplatePicker(
									selectedId: _selectedTemplateId,
									onChanged: (id) => setState(() => _selectedTemplateId = id),
								),
								const SizedBox(height: 20),
								ElevatedButton(onPressed: _savePreset, child: const Text('保存')),
							],
						),
					),
				),
			),
		);
	}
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
				child: DropdownButton<String?>
					(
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
