/// Phase 5 — Stub certificate pinning service for tests.
///
/// Returns [PinResult.noPin] for all hosts, effectively disabling
/// pinning. Tests that need to verify the pinning code path can
/// call [setHostResult] to override per-host.
library;

import 'dart:typed_data';
import 'certificate_pinning_service.dart';

class StubCertificatePinningService implements ICertificatePinningService {
  /// Per-host override. If a host is in this map, [validateCertificate]
  /// returns the configured result instead of [PinResult.noPin].
  final Map<String, PinResult> _hostResults = {};

  @override
  bool get isEnabled => false;

  @override
  Future<PinResult> validateCertificate({
    required String host,
    required List<Uint8List> certificateChainDer,
  }) async {
    return _hostResults[host] ?? PinResult.noPin;
  }

  /// Test helper: configure the result for a specific host.
  void setHostResult(String host, PinResult result) {
    _hostResults[host] = result;
  }

  /// Test helper: reset all overrides.
  void clear() => _hostResults.clear();
}
