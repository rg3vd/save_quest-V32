/// Phase 5 — SQLCipher-backed encryption service.
///
/// Production implementation of [IEncryptionService]. Uses
/// `flutter_secure_storage` to persist the encryption key in the
/// platform's secure enclave (Android Keystore / iOS Keychain).
///
/// NOTE: This file imports `flutter_secure_storage`, which requires
/// platform-specific setup. To enable in production:
///   1. Uncomment `flutter_secure_storage` in pubspec.yaml
///   2. Uncomment the imports and class body below
///   3. Configure Android Keystore fallback (see flutter_secure_storage docs)
///   4. Override [encryptionServiceProvider] in main.dart with this class
///
/// Tests use [StubEncryptionService] and are unaffected.
library;

// The imports below are commented out to keep this file compilable
// without the flutter_secure_storage dependency. Uncomment when enabling.
//
// import 'package:flutter_secure_storage/flutter_secure_storage.dart';
// import 'encryption_service.dart';
//
// class SqlcipherEncryptionService implements IEncryptionService {
//   static const String _keyStorageKey = 'piggyvault_db_encryption_key_v1';
//   static const AndroidOptions _androidOptions = AndroidOptions(
//     encryptedSharedPreferences: true,
//     resetOnError: true,
//   );
//   static const IOSOptions _iosOptions = IOSOptions(
//     accessibility: KeychainAccessibility.first_unlock,
//   );
//
//   final FlutterSecureStorage _storage;
//
//   SqlcipherEncryptionService({FlutterSecureStorage? storage})
//       : _storage = storage ?? const FlutterSecureStorage(
//           aOptions: _androidOptions,
//           iOptions: _iosOptions,
//         );
//
//   @override
//   bool get isEnabled => true;
//
//   @override
//   Future<bool> hasKey() async {
//     final existing = await _storage.read(key: _keyStorageKey);
//     return existing != null && existing.length == kEncryptionKeyHexLength;
//   }
//
//   @override
//   Future<String> getOrCreateEncryptionKey() async {
//     final existing = await _storage.read(key: _keyStorageKey);
//     if (existing != null && existing.length == kEncryptionKeyHexLength) {
//       return existing;
//     }
//
//     // First launch — generate and persist.
//     final newKey = generateEncryptionKey();
//     try {
//       await _storage.write(key: _keyStorageKey, value: newKey);
//     } catch (e) {
//       throw EncryptionUnavailableException(
//         'Failed to persist encryption key to secure storage: $e',
//       );
//     }
//
//     // Verify the write succeeded (some Keystore implementations silently fail).
//     final verified = await _storage.read(key: _keyStorageKey);
//     if (verified != newKey) {
//       throw const EncryptionUnavailableException(
//         'Secure storage write succeeded but read returned different value '
//         '(possibly corrupted Keystore)',
//       );
//     }
//
//     return newKey;
//   }
//
//   @override
//   Future<void> deleteKey() async {
//     await _storage.delete(key: _keyStorageKey);
//   }
// }

/// Placeholder so the file compiles. Remove when
/// SqlcipherEncryptionService is enabled.
class SqlcipherEncryptionServicePlaceholder {
  const SqlcipherEncryptionServicePlaceholder();
}
