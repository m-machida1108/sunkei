import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:sunkei/mvp_priority/storage/secure_store.dart';

/// SecureStore implementation using flutter_secure_storage for persistent storage.
/// On Android, uses Keystore. On iOS, uses Keychain.
class FlutterSecureStoreAdapter implements SecureStore {
  final FlutterSecureStorage _storage;

  FlutterSecureStoreAdapter(this._storage);

  @override
  Future<void> write(String key, String value) async {
    await _storage.write(key: key, value: value);
  }

  @override
  Future<String?> read(String key) async {
    return await _storage.read(key: key);
  }

  @override
  Future<void> delete(String key) async {
    await _storage.delete(key: key);
  }
}
