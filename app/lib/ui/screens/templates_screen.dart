import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../state/providers.dart';
import 'package:sunkei/mvp_priority/notification/message_template.dart';

class TemplatesScreen extends ConsumerStatefulWidget {
  const TemplatesScreen({super.key});

  @override
  ConsumerState<TemplatesScreen> createState() => _TemplatesScreenState();
}

class _TemplatesScreenState extends ConsumerState<TemplatesScreen> {
  void _showEditor({MessageTemplate? existing}) {
    final id = existing?.id ?? ref.read(uuidProvider).v4();
    final controller = TextEditingController(text: existing?.template ?? '');
    showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(existing == null ? 'New Template' : 'Edit Template'),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: controller, maxLines: 6, decoration: const InputDecoration(labelText: 'Template')),
              const SizedBox(height: 8),
              Text('Preview:', style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 6),
              Container(padding: const EdgeInsets.all(8), color: Colors.grey.shade100, child: Text(controller.text.replaceAll('{label}', 'Task').replaceAll('{duration}', '25'))),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(c).pop(), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              final text = controller.text;
              if (existing == null) {
                ref.read(templatesProvider.notifier).addTemplate(MessageTemplate(id: id, template: text));
              } else {
                ref.read(templatesProvider.notifier).updateTemplate(id, text);
              }
              Navigator.of(c).pop();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final templates = ref.watch(templatesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Message Templates')),
      body: templates.isEmpty
          ? const Center(child: Text('No templates defined'))
          : ListView.separated(
              itemCount: templates.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final t = templates[i];
                return ListTile(
                  title: Text(t.template.split('\n').first),
                  subtitle: Text('ID: ${t.id}'),
                  onTap: () => _showEditor(existing: t),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete),
                    onPressed: () => ref.read(templatesProvider.notifier).removeTemplate(t.id),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showEditor(),
        child: const Icon(Icons.add),
      ),
    );
  }
}
