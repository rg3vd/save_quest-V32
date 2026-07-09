/// Phase 5 — Root detection service tests.
///
/// Tests the [StubRootDetectionService] which exercises the same
/// code path as [PlayIntegrityRootDetectionService] minus the
/// platform call.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:piggyvault/core/security/root_detection_service.dart';
import 'package:piggyvault/core/security/stub_root_detection_service.dart';

void main() {
  group('StubRootDetectionService', () {
    late StubRootDetectionService service;

    setUp(() {
      service = StubRootDetectionService();
    });

    test('isEnabled is false (stub)', () {
      expect(service.isEnabled, isFalse);
    });

    test('defaults to secure', () async {
      final result = await service.checkDeviceSecurity();
      expect(result.status, DeviceSecurityStatus.secure);
      expect(result.isSecure, isTrue);
      expect(result.shouldBlockAccess, isFalse);
    });

    test('setCompromised configures compromised result', () async {
      service.setCompromised(
        reasons: {CompromiseReason.playIntegrityFailed},
      );
      final result = await service.checkDeviceSecurity();
      expect(result.status, DeviceSecurityStatus.compromised);
      expect(result.isSecure, isFalse);
      expect(result.shouldBlockAccess, isTrue);
      expect(result.reasons, contains(CompromiseReason.playIntegrityFailed));
    });

    test('setSecure configures secure result', () async {
      service.setCompromised();
      service.setSecure();
      final result = await service.checkDeviceSecurity();
      expect(result.isSecure, isTrue);
    });

    test('simulateError throws on checkDeviceSecurity', () async {
      service.simulateError = true;
      expect(
        service.checkDeviceSecurity(),
        throwsA(isA<Exception>()),
      );
    });

    test('delay is respected', () async {
      service.delay = const Duration(milliseconds: 50);
      final stopwatch = Stopwatch()..start();
      await service.checkDeviceSecurity();
      stopwatch.stop();
      expect(stopwatch.elapsedMilliseconds, greaterThanOrEqualTo(40));
    });
  });

  group('DeviceSecurityResult', () {
    test('secure status → isSecure true, shouldBlockAccess false', () {
      const result = DeviceSecurityResult(
        status: DeviceSecurityStatus.secure,
      );
      expect(result.isSecure, isTrue);
      expect(result.shouldBlockAccess, isFalse);
    });

    test('compromised status → shouldBlockAccess true', () {
      const result = DeviceSecurityResult(
        status: DeviceSecurityStatus.compromised,
        reasons: {CompromiseReason.cydiaDetected},
      );
      expect(result.isSecure, isFalse);
      expect(result.shouldBlockAccess, isTrue);
    });

    test('unknown status → shouldBlockAccess true (fail-safe)', () {
      const result = DeviceSecurityResult(
        status: DeviceSecurityStatus.unknown,
        reasons: {CompromiseReason.checkError},
      );
      expect(result.shouldBlockAccess, isTrue,
          reason: 'unknown status must block access for safety');
    });

    test('toString includes status and reasons', () {
      const result = DeviceSecurityResult(
        status: DeviceSecurityStatus.compromised,
        reasons: {CompromiseReason.playIntegrityFailed},
      );
      final s = result.toString();
      expect(s, contains('compromised'));
      expect(s, contains('playIntegrityFailed'));
    });
  });

  group('CompromiseReason enum', () {
    test('all reasons are distinct', () {
      final values = CompromiseReason.values.toSet();
      expect(values.length, CompromiseReason.values.length,
          reason: 'no duplicate enum values');
    });

    test('covers Android + iOS + generic cases', () {
      expect(CompromiseReason.values, contains(CompromiseReason.playIntegrityFailed));
      expect(CompromiseReason.values, contains(CompromiseReason.cydiaDetected));
      expect(CompromiseReason.values, contains(CompromiseReason.checkError));
    });
  });
}
