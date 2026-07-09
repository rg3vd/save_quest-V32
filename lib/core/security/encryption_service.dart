/// Phase 5 — SQLCipher Encryption & Security Hardening.
///
/// Abstract contract for database encryption. Implementations:
///   - [SqlcipherEncryptionService] — production, uses flutter_secure_storage
///     to persist a per-device AES-256 key, passes it to SQLCipher via
///     `PRAGMA key`.
///   - [StubEncryptionService] — test/debug, returns a fixed key without
///     touching platform APIs. NEVER use in production.
///
/// Security contract:
///   1. The encryption key is generated once on first launch using a
///      cryptographically secure random source (256 bits / 32 bytes).
///   2. The key is stored ONLY in the platform's secure enclave
///      (Android Keystore via flutter_secure_storage; iOS Keychain).
///      It is NEVER written to Hive, SharedPreferences, or a file.
///   3. The key is held in memory only as long as needed to open the
///      database. After [AppDatabase] opens, the key should be cleared
///      from memory (best-effort — Dart's GC makes this imprecise).
///   4. The key is NEVER logged, NEVER sent over the network, NEVER
///      included in backups.
///   5. If the key is lost (e.g. user wipes Keystore), the database
///      becomes unrecoverable. This is by design.
library;

import 'dart:math';

/// Abstract contract — pure Dart, no platform imports.
abstract class IEncryptionService {
  /// Returns the 32-byte AES-256 key as a hex string (64 chars).
  ///
  /// If no key exists yet (first launch), generates one and persists
  /// it to the platform's secure storage. Subsequent calls return the
  /// same key.
  ///
  /// Throws [EncryptionUnavailableException] if the platform's secure
  /// storage is not available (e.g. rooted device with tampered
  /// Keystore).
  Future<String> getOrCreateEncryptionKey();

  /// Returns true if a key already exists in secure storage.
  /// Used by the app to distinguish "first launch" from "subsequent".
  Future<bool> hasKey();

  /// Permanently deletes the encryption key from secure storage.
  /// The database becomes unrecoverable. Used for "factory reset"
  /// flows only.
  Future<void> deleteKey();

  /// Whether this implementation is enabled (i.e. will actually
  /// encrypt). Stub implementations return `false` so callers can
  /// skip encryption in debug builds.
  bool get isEnabled;
}

/// Thrown when secure storage is unavailable or tampered with.
class EncryptionUnavailableException implements Exception {
  final String reason;
  const EncryptionUnavailableException(this.reason);
  @override
  String toString() =>
      'EncryptionUnavailableException: $reason';
}

/// Length of the encryption key in bytes (AES-256).
const int kEncryptionKeyBytes = 32;

/// Length of the hex-encoded key string (2 chars per byte).
const int kEncryptionKeyHexLength = kEncryptionKeyBytes * 2;

/// Generates a cryptographically secure 32-byte random key and
/// returns it as a 64-char lowercase hex string.
///
/// Used by [IEncryptionService.getOrCreateEncryptionKey] implementations
/// and by tests that need to synthesize keys.
String generateEncryptionKey() {
  final random = Random.secure();
  final bytes = List<int>.generate(kEncryptionKeyBytes, (_) => random.nextInt(256));
  return Hex.encode(bytes);
}

/// Hex codec — avoids importing dart:convert's hex (not available
/// pre-2.19). Simple implementation.
class Hex {
  static String encode(List<int> bytes) {
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  static List<int> decode(String hex) {
    if (hex.length % 2 != 0) {
      throw FormatException('Hex string must have even length');
    }
    final result = <int>[];
    for (var i = 0; i < hex.length; i += 2) {
      result.add(int.parse(hex.substring(i, i + 2), radix: 16));
    }
    return result;
  }
}
