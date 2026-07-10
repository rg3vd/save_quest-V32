/// Phase 5 — Root / Jailbreak detection.
///
/// Abstract contract — same pattern as encryption services:
///   - [PlayIntegrityRootDetectionService] (Android, scaffolded)
///   - [JailbreakDetectionService] (iOS, scaffolded)
///   - [StubRootDetectionService] (tests/debug)
///
/// When root/jailbreak is detected, the app should:
///   1. Block access to financial data (deposits, balances, sync).
///   2. Show a non-dismissible warning dialog explaining the risk.
///   3. Allow read-only access to non-sensitive settings (theme, locale)
///      so the user can still dismiss the app gracefully.
///
/// NOTE: Root detection is best-effort. A determined attacker with
/// physical access + Frida can bypass any client-side check. The goal
/// is to raise the bar for casual data extraction, not to provide
/// absolute security.
library;

/// Result of a root/jailbreak check.
enum DeviceSecurityStatus {
  /// Device passes all integrity checks.
  /// Safe to access financial data.
  secure,

  /// Device appears to be rooted (Android) or jailbroken (iOS).
  /// Block access to financial data; show warning.
  compromised,

  /// Could not determine (e.g. Play Integrity API returned an error,
  /// or the check timed out). Treat as compromised for safety.
  unknown,
}

/// Reasons a device was flagged as compromised. Used for analytics
/// and user-facing warnings.
enum CompromiseReason {
  /// Android: Play Integrity API did not return MEETS_DEVICE_INTEGRITY.
  playIntegrityFailed,

  /// Android: Play Integrity API returned MEETS_BASIC_INTEGRITY only
  /// (no device or strong integrity).
  playIntegrityBasicOnly,

  /// iOS: detected Cydia substrate or alternative app store.
  cydiaDetected,

  /// iOS: detected writable system directories (/etc, /bin).
  writableSystemDir,

  /// iOS: detected /bin/bash or SSH binary.
  sshBinaryDetected,

  /// Generic: the integrity check threw an exception.
  checkError,

  /// Generic: the integrity check timed out.
  checkTimeout,
}

class DeviceSecurityResult {
  final DeviceSecurityStatus status;
  final Set<CompromiseReason> reasons;

  const DeviceSecurityResult({
    required this.status,
    this.reasons = const {},
  });

  /// Convenience: true if the device is safe to use.
  bool get isSecure => status == DeviceSecurityStatus.secure;

  /// Convenience: true if financial data access should be blocked.
  bool get shouldBlockAccess =>
      status != DeviceSecurityStatus.secure;

  @override
  String toString() =>
      'DeviceSecurityResult(status: $status, reasons: $reasons)';
}

/// Abstract contract — pure Dart.
abstract class IRootDetectionService {
  /// Runs all available integrity checks and returns the aggregate
  /// result. May take several seconds on first run (Play Integrity
  /// API requires a network round-trip).
  ///
  /// Implementations should cache the result for the app session —
  /// calling this multiple times is expensive.
  Future<DeviceSecurityResult> checkDeviceSecurity();

  /// Whether this implementation is enabled (i.e. performs real
  /// checks). Stub returns false.
  bool get isEnabled;
}

/// Abstract contract for the iOS jailbreak detection part.
///
/// Implementations call platform channels to check for:
///   - Cydia.app presence
///   - /bin/bash, /bin/sh, /usr/sbin/sshd binaries
///   - Writable /etc, /bin directories
///   - apt/apt-get repositories
///
/// See [JailbreakDetectionServicePlaceholder] for the scaffolded
/// platform-channel implementation.
abstract class IJailbreakDetector {
  Future<bool> isJailbroken();
}
