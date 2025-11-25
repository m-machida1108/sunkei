class MessageTemplate {
  final String id;
  final String template;

  MessageTemplate({required this.id, required this.template});

  /// Render template by replacing `{key}` with values from context.
  String render(Map<String, String> context) {
    var out = template;
    context.forEach((k, v) {
      out = out.replaceAll('{$k}', v);
    });
    return out;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'template': template,
  };

  factory MessageTemplate.fromJson(Map<String, dynamic> json) => MessageTemplate(
    id: json['id'] as String,
    template: json['template'] as String,
  );
}
