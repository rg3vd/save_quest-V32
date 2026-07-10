/// Phase 5 — Stub root detection for tests.
///
/// Returns a configurable [DeviceSecurityResult] so tests can verify
/// both the "secure" and "compromised" code paths without needing
/// Play Integrity API setup or platform channels.
library;

import 'root_detection_service.dart';

class StubRootDetectionService implements IRootDetectionService {
  /// The result that [checkDeviceSecurity] will return.
  /// Defaults to [DeviceSecurityStatus.secure].
  DeviceSecurityResult stubResult = const DeviceSecurityResult(
    status: DeviceSecurityStatus.secure,
  );

  /// If true, [checkDeviceSecurity] throws to simulate an API error.
  bool simulateError = false;

  /// Simulated delay before the result is returned. Tests can set
  /// this to zero for fast tests or non-zero to test timeout handling.
  Duration delay = Duration.zero;

  @override
  bool get isEnabled => false;

  @override
  Future<DeviceSecurityResult> checkDeviceSecurity() async {
    if (delay > Duration.zero) {
      await Future.delayed(delay);
    }
    if (simulateError) {
      throw Exception('stub: simulateError is true');
    }
    return stubResult;
  }

  /// Test helper: configure the stub to report a compromised device.
  void setCompromised({
    Set<CompromiseReason> reasons = const {
      CompromiseReason.playIntegrityFailed,
    },
  }) {
    stubResult = DeviceSecurityResult(
      status: DeviceSecurityStatus.compromised,
      reasons: reasons,
    );
  }

  /// Test helper: configure the stub to report a secure device.
  void setSecure() {
    stubResult = const DeviceSecurityResult(
      status: DeviceSecurityStatus.secure,
    );
  }
}
