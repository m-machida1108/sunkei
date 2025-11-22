/// SecureStore abstraction for saving sensitive values (e.g. Slack webhook URL).
abstract class SecureStore {
  /// Save a value for [key].
  Future<void> write(String key, String value);

  /// Read a value for [key], or null if not present.
  Future<String?> read(String key);

  /// Delete a stored value.
  Future<void> delete(String key);
}

/// Simple in-memory SecureStore for tests and in-memory operation.
class InMemorySecureStore implements SecureStore {
  final Map<String, String> _map = {};

  @override
  Future<void> write(String key, String value) async {
    _map[key] = value;
  }

  @override
  Future<String?> read(String key) async {
    return _map[key];
  }

  @override
  Future<void> delete(String key) async {
    _map.remove(key);
  }
}
