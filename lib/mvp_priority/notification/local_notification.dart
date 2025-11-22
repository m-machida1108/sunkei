class LocalNotification {
  final String title;
  final String body;
  final DateTime? triggerAt;

  LocalNotification({required this.title, required this.body, this.triggerAt}) {
    _validate();
  }

  void _validate() {
    if (title.isEmpty) throw ArgumentError.value(title, 'title', 'must not be empty');
    if (body.isEmpty) throw ArgumentError.value(body, 'body', 'must not be empty');
  }

  /// Convert to a payload suitable for a platform API or test assertion.
  Map<String, dynamic> toSystemPayload() => {
        'title': title,
        'body': body,
        'triggerAt': triggerAt?.toIso8601String(),
      };
}
