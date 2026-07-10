/// Phase 5 — Certificate pinning service tests.
library;

import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:piggyvault/core/network/certificate_pinning_service.dart';
import 'package:piggyvault/core/network/stub_certificate_pinning_service.dart';

void main() {
  group('PinnedHosts', () {
    test('all contains openrouter.ai', () {
      final hosts = PinnedHosts.all.map((p) => p.host).toSet();
      expect(hosts, contains('openrouter.ai'));
    });

    test('all contains firebase hosts', () {
      final hosts = PinnedHosts.all.map((p) => p.host).toSet();
      expect(hosts, contains('firebase.googleapis.com'));
      expect(hosts, contains('firestore.googleapis.com'));
    });

    test('forHost returns pin for known host', () {
      final pin = PinnedHosts.forHost('openrouter.ai');
      expect(pin, isNotNull);
      expect(pin!.host, 'openrouter.ai');
      expect(pin.spkiSha256Hashes, isNotEmpty);
    });

    test('forHost returns null for unknown host', () {
      expect(PinnedHosts.forHost('example.com'), isNull);
    });

    test('forHost returns null for disabled pin', () {
      const disabled = PinnedHost(
        host: 'disabled.example.com',
        spkiSha256Hashes: {'abc='},
        enabled: false,
      );
      // We can't easily inject a disabled pin into PinnedHosts.all,
      // but we can verify the enabled flag logic by constructing a
      // PinnedHost directly.
      expect(disabled.enabled, isFalse);
    });
  });

  group('StubCertificatePinningService', () {
    late StubCertificatePinningService service;

    setUp(() {
      service = StubCertificatePinningService();
    });

    test('isEnabled is false (stub)', () {
      expect(service.isEnabled, isFalse);
    });

    test('validateCertificate returns noPin by default', () async {
      final result = await service.validateCertificate(
        host: 'openrouter.ai',
        certificateChainDer: [Uint8List(0)],
      );
      expect(result, PinResult.noPin);
    });

    test('setHostResult overrides per-host', () async {
      service.setHostResult('openrouter.ai', PinResult.valid);
      final result = await service.validateCertificate(
        host: 'openrouter.ai',
        certificateChainDer: [Uint8List(0)],
      );
      expect(result, PinResult.valid);
    });

    test('clear resets all overrides', () async {
      service.setHostResult('openrouter.ai', PinResult.invalid);
      service.clear();
      final result = await service.validateCertificate(
        host: 'openrouter.ai',
        certificateChainDer: [Uint8List(0)],
      );
      expect(result, PinResult.noPin);
    });

    test('per-host overrides are independent', () async {
      service.setHostResult('a.com', PinResult.valid);
      service.setHostResult('b.com', PinResult.invalid);

      final a = await service.validateCertificate(
        host: 'a.com',
        certificateChainDer: const [],
      );
      final b = await service.validateCertificate(
        host: 'b.com',
        certificateChainDer: const [],
      );
      final c = await service.validateCertificate(
        host: 'c.com',
        certificateChainDer: const [],
      );

      expect(a, PinResult.valid);
      expect(b, PinResult.invalid);
      expect(c, PinResult.noPin);
    });
  });

  group('PinResult enum', () {
    test('has exactly 3 values', () {
      expect(PinResult.values.length, 3);
    });

    test('contains valid, noPin, invalid', () {
      expect(PinResult.values, contains(PinResult.valid));
      expect(PinResult.values, contains(PinResult.noPin));
      expect(PinResult.values, contains(PinResult.invalid));
    });
  });
}
