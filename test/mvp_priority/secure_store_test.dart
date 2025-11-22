import 'package:test/test.dart';
import 'package:sunkei/mvp_priority/storage/secure_store.dart';

void main() {
  group('InMemorySecureStore', () {
    test('write/read/delete flow', () async {
      final s = InMemorySecureStore();
      expect(await s.read('k'), isNull);
      await s.write('k', 'v');
      expect(await s.read('k'), equals('v'));
      await s.delete('k');
      expect(await s.read('k'), isNull);
    });
  });
}
