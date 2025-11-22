import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../state/providers.dart';
import 'package:sunkei/mvp_priority/notification/notification_setting.dart';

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
      // default toggles; in a real app load saved setting
      _enableLocal = true;
      _enableSlack = webhook != null;
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final adapter = ref.read(domainAdapterProvider);
    if (_enableSlack) {
      await adapter.saveSlackWebhook('default', _webhookController.text);
    } else {
      // delete by saving empty
      await adapter.saveSlackWebhook('default', '');
    }
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Notification settings saved')));
  }

  @override
  void dispose() {
    _webhookController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notification Settings')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SwitchListTile(
                title: const Text('Enable local notifications'),
                value: _enableLocal,
                onChanged: (v) => setState(() => _enableLocal = v),
              ),
              SwitchListTile(
                title: const Text('Enable Slack notifications'),
                value: _enableSlack,
                onChanged: (v) => setState(() => _enableSlack = v),
              ),
              TextFormField(
                controller: _webhookController,
                decoration: const InputDecoration(labelText: 'Slack webhook URL'),
                validator: (v) {
                  if (_enableSlack) {
                    if (v == null || v.isEmpty) return 'Enter webhook URL';
                    if (!v.startsWith('http://') && !v.startsWith('https://')) return 'Must start with http:// or https://';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),
              ElevatedButton(onPressed: _save, child: const Text('Save')),
            ],
          ),
        ),
      ),
    );
  }
}
