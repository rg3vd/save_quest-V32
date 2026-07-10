/// Phase 5 — Stub encryption service for tests and debug builds.
///
/// Returns a deterministic key without touching platform APIs. This
/// allows the encryption code path to be exercised in pure-Dart tests
/// (which cannot access flutter_secure_storage or SQLCipher native
/// libraries).
///
/// IMPORTANT: This implementation provides NO security. The "key" is
/// a constant string baked into the source code. Use ONLY in:
///   - Unit tests
///   - Integration tests
///   - Debug builds where you want to exercise the encryption code path
///     without setting up SQLCipher native libs
library;

import 'encryption_service.dart';

class StubEncryptionService implements IEncryptionService {
  /// In-memory storage so tests can verify the key persists across
  /// multiple calls within a single test run.
  String? _key;

  /// If `true`, [getOrCreateEncryptionKey] throws
  /// [EncryptionUnavailableException]. Tests use this to simulate
  /// Keystore corruption.
  bool simulateUnavailable = false;

  @override
  bool get isEnabled => false; // stub — does NOT actually encrypt

  @override
  Future<bool> hasKey() async => _key != null;

  @override
  Future<String> getOrCreateEncryptionKey() async {
    if (simulateUnavailable) {
      throw const EncryptionUnavailableException(
        'stub: simulateUnavailable is true',
      );
    }
    // Return existing key if set; otherwise generate a new one.
    // Tests can call [seedKey] to pre-set a specific key.
    _key ??= generateEncryptionKey();
    return _key!;
  }

  @override
  Future<void> deleteKey() async {
    _key = null;
  }

  /// Test helper: pre-seed a specific key for deterministic assertions.
  void seedKey(String key) {
    if (key.length != kEncryptionKeyHexLength) {
      throw ArgumentError(
        'Key must be $kEncryptionKeyHexLength hex chars, got ${key.length}',
      );
    }
    _key = key;
  }
}

/// Test helper: returns a fixed, well-known key. Useful for tests
/// that need to verify the SQLCipher PRAGMA key format without
/// generating a random one each run.
const String kStubEncryptionKey =
    'a1b2c3d4e5f6a7b8c9d0e1f2a3b4c5d6a7b8c9d0e1f2a3b4c5d6a7b8c9d0e1f2';
