import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sunkei/mvp_priority/notification/message_template.dart';

class TemplatesNotifier extends StateNotifier<List<MessageTemplate>> {
  static const _key = 'message_templates';
  
  TemplatesNotifier(): super([]) {
    _loadTemplates();
  }

  Future<void> _loadTemplates() async {
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString(_key);
    if (json != null) {
      try {
        final list = jsonDecode(json) as List;
        state = list.map((e) => MessageTemplate.fromJson(e as Map<String, dynamic>)).toList();
      } catch (e) {
        // Failed to load, keep empty
      }
    }
  }

  Future<void> _saveTemplates() async {
    final prefs = await SharedPreferences.getInstance();
    final json = jsonEncode(state.map((t) => t.toJson()).toList());
    await prefs.setString(_key, json);
  }

  void addTemplate(MessageTemplate t) {
    state = [...state, t];
    _saveTemplates();
  }

  void updateTemplate(String id, String template) {
    state = state.map((t) => t.id == id ? MessageTemplate(id: id, template: template) : t).toList();
    _saveTemplates();
  }

  void removeTemplate(String id) {
    state = state.where((t) => t.id != id).toList();
    _saveTemplates();
  }
}
