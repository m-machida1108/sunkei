import 'package:test/test.dart';
import 'package:sunkei/mvp_priority/exceptions/domain_exceptions.dart';

void main() {
  group('DomainExceptions', () {
    test('types and messages', () {
      final v = ValidationException('bad');
      expect(v, isA<DomainException>());
      expect(v.toString(), contains('bad'));
      final p = PersistenceException('fail');
      expect(p.toString(), contains('fail'));
    });
  });
}
