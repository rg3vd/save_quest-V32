/// Phase 5 — Secure storage for sensitive app secrets (API keys, tokens).
///
/// Abstract contract — same pattern as [IEncryptionService]:
///   - [FlutterSecureStorageService] (production, scaffolded)
///   - [StubSecureStorageService] (tests/debug)
///
/// Currently used for:
///   - OpenRouter API key (was stored in Hive plaintext — Phase 5
///     migrates it to secure storage)
///   - (future) Firebase auth tokens, payment provider tokens
library;

/// Abstract contract for storing small secrets securely.
abstract class ISecureStorageService {
  /// Reads a secret by key. Returns null if not present.
  Future<String?> read(String key);

  /// Writes a secret. Overwrites any existing value.
  Future<void> write(String key, String value);

  /// Deletes a secret. No-op if the key doesn't exist.
  Future<void> delete(String key);

  /// Whether this implementation is backed by a real secure enclave.
  bool get isEnabled;
}

/// Well-known keys used across the app. Centralized to avoid typos.
class SecureStorageKeys {
  /// OpenRouter API key (migrated from Hive `_keyOpenRouterApiKey`).
  static const String openRouterApiKey = 'openrouter_api_key_v1';

  /// (future) Cloud sync auth token.
  static const String syncAuthToken = 'sync_auth_token_v1';

  /// (future) User-selected PIN hash (not the PIN itself).
  static const String pinHash = 'app_pin_hash_v1';

  const SecureStorageKeys._();
}
