class SlackWebhook {
  final String url;
  final String? displayName;

  SlackWebhook({required this.url, this.displayName}) {
    _validate();
  }

  void _validate() {
    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      throw ArgumentError.value(url, 'url', 'must be a valid http/https URL');
    }
  }

  String masked() {
    if (url.length <= 8) return '***';
    return url.substring(0, 8) + '...' + url.substring(url.length - 4);
  }
}
