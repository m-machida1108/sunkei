import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../state/providers.dart';
import 'dart:core';

class NotificationSettingsScreen extends ConsumerStatefulWidget {
	const NotificationSettingsScreen({super.key});

	@override
	ConsumerState<NotificationSettingsScreen> createState() => _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState extends ConsumerState<NotificationSettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _webhookController = TextEditingController();
  bool _enableLocal = true;
  bool _enableSlack = false;

	@override
	void initState() {
		super.initState();
		_load();
	}

	Future<void> _load() async {
		final adapter = ref.read(domainAdapterProvider);
		final webhook = await adapter.loadSlackWebhook('default');
		setState(() {
			_webhookController.text = webhook?.url ?? '';
			_enableLocal = true;
			_enableSlack = webhook != null;
		});
	}

	bool _isValidWebhook(String input) {
		final trimmed = input.trim();
		if (trimmed.isEmpty) return false;
		final uri = Uri.tryParse(trimmed);
		if (uri == null) return false;
		if (!(uri.scheme == 'http' || uri.scheme == 'https')) return false;
		if (uri.host.isEmpty) return false;
		return true;
	}

	Future<void> _save() async {
		if (!_formKey.currentState!.validate()) return;
		final adapter = ref.read(domainAdapterProvider);
		try {
			if (_enableSlack) {
				final value = _webhookController.text.trim();
				if (!_isValidWebhook(value)) {
					ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Slack webhook の URL を確認してください')));
					return;
				}
				await adapter.saveSlackWebhook('default', value);
			} else {
				await adapter.saveSlackWebhook('default', '');
			}
			ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('通知設定を保存しました')));
		} catch (e) {
			ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('保存に失敗しました: $e')));
		}
	}

	@override
	void dispose() {
		_webhookController.dispose();
		super.dispose();
	}

	@override
	Widget build(BuildContext context) {
		return Scaffold(
			appBar: AppBar(title: const Text('通知設定')),
			body: Padding(
				padding: const EdgeInsets.all(16.0),
				child: Form(
					key: _formKey,
					child: Column(
						crossAxisAlignment: CrossAxisAlignment.stretch,
						children: [
							SwitchListTile(
								title: const Text('ローカル通知を有効にする'),
								value: _enableLocal,
								onChanged: (v) => setState(() => _enableLocal = v),
							),
							SwitchListTile(
								title: const Text('Slack通知を有効にする'),
								value: _enableSlack,
								onChanged: (v) => setState(() => _enableSlack = v),
							),
							TextFormField(
								controller: _webhookController,
								enabled: _enableSlack,
								decoration: const InputDecoration(labelText: 'Slack Webhook URL'),
								validator: (v) {
									if (_enableSlack) {
										final value = v?.trim() ?? '';
										if (!_isValidWebhook(value)) return '有効な URL (http/https) を入力してください';
									}
									return null;
								},
							),
							const SizedBox(height: 20),
							ElevatedButton(onPressed: _save, child: const Text('保存')),
						],
					),
				),
			),
		);
	}
}
