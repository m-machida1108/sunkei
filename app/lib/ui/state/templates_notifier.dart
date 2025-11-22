import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sunkei/mvp_priority/notification/message_template.dart';

class TemplatesNotifier extends StateNotifier<List<MessageTemplate>> {
  TemplatesNotifier(): super([]);

  void addTemplate(MessageTemplate t) {
    state = [...state, t];
  }

  void updateTemplate(String id, String template) {
    state = state.map((t) => t.id == id ? MessageTemplate(id: id, template: template) : t).toList();
  }

  void removeTemplate(String id) {
    state = state.where((t) => t.id != id).toList();
  }
}
