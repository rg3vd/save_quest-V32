/// Phase 5 — Certificate pinning for outbound HTTPS requests.
///
/// Abstract contract + stub implementation. The production
/// implementation uses `dart:io` `SecurityContext` with pinned
/// SPKI hashes for:
///   - openrouter.ai (Claude API)
///   - firebase.googleapis.com (Firestore)
///   - firestore.googleapis.com
///
/// NOTE: Full certificate pinning in Flutter requires either:
///   1. `dio_certificate_pinning` package (Dio-only, not http package)
///   2. Custom `HttpClientAdapter` with `SecurityContext`
///   3. Platform-native pinning (Android Network Security Config, iOS ATS)
///
/// This file provides the contract + a no-op stub. Production
/// deployment requires choosing option 1 or 2 above and configuring
/// the pinned hashes (which rotate periodically — see
/// https://improvinguw.wordpress.com/2016/06/13/certificate-pinning/).
library;

import 'dart:typed_data';

/// A pinned certificate hash. SPKI (Subject Public Key Info) hash
/// is preferred over full certificate hash because it survives
/// intermediate certificate rotation.
class PinnedHost {
  /// Hostname to pin (e.g. 'openrouter.ai').
  final String host;

  /// SHA-256 hash of the certificate's SPKI, base64-encoded.
  /// Generate with:
  ///   openssl s_client -connect openrouter.ai:443 2>/dev/null | \
  ///   openssl x509 -pubkey -noout | \
  ///   openssl pkey -pubin -outform der | \
  ///   openssl dgst -sha256 -binary | \
  ///   base64
  final Set<String> spkiSha256Hashes;

  /// Whether the pin is enabled. Set to false to temporarily
  /// disable a pin (e.g. during certificate rotation).
  final bool enabled;

  const PinnedHost({
    required this.host,
    required this.spkiSha256Hashes,
    this.enabled = true,
  });

  @override
  String toString() =>
      'PinnedHost($host, ${spkiSha256Hashes.length} pins, enabled=$enabled)';
}

/// Well-known pinned hosts for the app. Update these when
/// certificates rotate (typically every 1-2 years).
///
/// IMPORTANT: The hashes below are PLACEHOLDERS. Before enabling
/// pinning in production, replace them with real SPKI hashes
/// obtained from the live endpoints using the openssl command in
/// [PinnedHost] docs.
class PinnedHosts {
  static const List<PinnedHost> all = [
    PinnedHost(
      host: 'openrouter.ai',
      spkiSha256Hashes: {
        // PLACEHOLDER — replace with real hash before enabling.
        'd6qzRu9zOECb90Vezn6BH2gVMjX0gRWaA9bqgJLwMEo=',
        // Backup pin (next cert rotation) — also replace.
        'mBmWjOZ2lqgJLwMEoRWaA9bqgd6qzRu9zOECb90Vezn=',
      },
    ),
    PinnedHost(
      host: 'firebase.googleapis.com',
      spkiSha256Hashes: {
        // PLACEHOLDER — replace with real hash before enabling.
        'YLh1dUR9y6Kja30RrAn7JKnbQG/uEtLMkBgFF2Fuihg=',
      },
    ),
    PinnedHost(
      host: 'firestore.googleapis.com',
      spkiSha256Hashes: {
        // PLACEHOLDER — replace with real hash before enabling.
        'YLh1dUR9y6Kja30RrAn7JKnbQG/uEtLMkBgFF2Fuihg=',
      },
    ),
  ];

  /// Look up the pin for a given host. Returns null if the host is
  /// not pinned (i.e. should use normal TLS validation).
  static PinnedHost? forHost(String host) {
    for (final p in all) {
      if (p.host == host && p.enabled) return p;
    }
    return null;
  }
}

/// Result of a certificate pinning check.
enum PinResult {
  /// Certificate matches a pinned hash.
  valid,

  /// No pin configured for this host — fall back to normal TLS.
  noPin,

  /// Certificate does NOT match any pinned hash — block the request.
  invalid,
}

/// Abstract contract for certificate pinning validation.
abstract class ICertificatePinningService {
  /// Validate the presented certificate chain against the pinned
  /// hashes for [host].
  ///
  /// Returns:
  ///   - [PinResult.valid] if a pin exists and matches
  ///   - [PinResult.noPin] if no pin exists for this host
  ///   - [PinResult.invalid] if a pin exists but does NOT match
  Future<PinResult> validateCertificate({
    required String host,
    required List<Uint8List> certificateChainDer,
  });

  /// Whether pinning is enabled. Stub returns false.
  bool get isEnabled;
}
