/// Phase 5 — Encryption service tests.
///
/// Tests the [StubEncryptionService] (which exercises the same code
/// path as [SqlcipherEncryptionService] minus the platform call).
/// Also tests [generateEncryptionKey] and [Hex] codec.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:piggyvault/core/security/encryption_service.dart';
import 'package:piggyvault/core/security/stub_encryption_service.dart';

void main() {
  group('generateEncryptionKey', () {
    test('returns 64-char hex string (32 bytes)', () {
      final key = generateEncryptionKey();
      expect(key.length, kEncryptionKeyHexLength);
      expect(RegExp(r'^[0-9a-f]+$').hasMatch(key), isTrue,
          reason: 'key must be lowercase hex');
    });

    test('each call returns a different key (random)', () {
      final k1 = generateEncryptionKey();
      final k2 = generateEncryptionKey();
      expect(k1, isNot(equals(k2)),
          reason: 'two consecutive calls should produce different keys');
    });

    test('key decodes to exactly 32 bytes', () {
      final key = generateEncryptionKey();
      final bytes = Hex.decode(key);
      expect(bytes.length, kEncryptionKeyBytes);
    });
  });

  group('Hex codec', () {
    test('encode → decode roundtrip', () {
      final bytes = [0x00, 0x01, 0xfe, 0xff, 0xa5, 0x5a];
      final encoded = Hex.encode(bytes);
      expect(encoded, '0001feffa55a');
      final decoded = Hex.decode(encoded);
      expect(decoded, bytes);
    });

    test('decode throws on odd-length input', () {
      expect(() => Hex.decode('abc'), throwsA(isA<FormatException>()));
    });

    test('encode produces lowercase', () {
      expect(Hex.encode([0xab, 0xcd]), 'abcd');
    });
  });

  group('StubEncryptionService', () {
    late StubEncryptionService service;

    setUp(() {
      service = StubEncryptionService();
    });

    test('isEnabled is false (stub)', () {
      expect(service.isEnabled, isFalse);
    });

    test('hasKey returns false initially', () async {
      expect(await service.hasKey(), isFalse);
    });

    test('getOrCreateEncryptionKey generates a key on first call', () async {
      final key = await service.getOrCreateEncryptionKey();
      expect(key.length, kEncryptionKeyHexLength);
      expect(await service.hasKey(), isTrue);
    });

    test('getOrCreateEncryptionKey returns same key on subsequent calls',
        () async {
      final k1 = await service.getOrCreateEncryptionKey();
      final k2 = await service.getOrCreateEncryptionKey();
      expect(k1, equals(k2),
          reason: 'subsequent calls should return the same persisted key');
    });

    test('seedKey pre-sets a specific key', () async {
      service.seedKey(kStubEncryptionKey);
      expect(await service.hasKey(), isTrue);
      final key = await service.getOrCreateEncryptionKey();
      expect(key, kStubEncryptionKey);
    });

    test('seedKey rejects keys of wrong length', () {
      expect(
        () => service.seedKey('tooshort'),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('deleteKey clears the stored key', () async {
      await service.getOrCreateEncryptionKey();
      expect(await service.hasKey(), isTrue);

      await service.deleteKey();
      expect(await service.hasKey(), isFalse);

      // Next getOrCreate generates a NEW key (different from the first).
      final k1 = await service.getOrCreateEncryptionKey();
      await service.deleteKey();
      final k2 = await service.getOrCreateEncryptionKey();
      expect(k1, isNot(equals(k2)));
    });

    test('simulateUnavailable throws EncryptionUnavailableException',
        () async {
      service.simulateUnavailable = true;
      expect(
        service.getOrCreateEncryptionKey(),
        throwsA(isA<EncryptionUnavailableException>()),
      );
    });
  });

  group('EncryptionUnavailableException', () {
    test('includes reason in toString', () {
      const exc = EncryptionUnavailableException('Keystore corrupted');
      expect(exc.toString(), contains('Keystore corrupted'));
      expect(exc.toString(), contains('EncryptionUnavailableException'));
    });
  });

  group('IEncryptionService contract', () {
    test('StubEncryptionService implements IEncryptionService', () {
      IEncryptionService service = StubEncryptionService();
      expect(service, isA<IEncryptionService>());
    });
  });
}
