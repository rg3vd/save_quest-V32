/// Phase 5 — Riverpod providers for security services.
///
/// In production, override these in main.dart with the real
/// implementations:
///   - SqlcipherEncryptionService
///   - FlutterSecureStorageService
///   - PlayIntegrityRootDetectionService (Android) / JailbreakDetectionService (iOS)
///   - (CertificatePinningService is wired into SecureHttpClient)
///
/// In tests, override with the stub implementations.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/providers.dart';
import 'encryption_service.dart';
import 'secure_storage_service.dart';
import 'root_detection_service.dart';
import 'stub_encryption_service.dart';
import 'stub_secure_storage_service.dart';
import 'stub_root_detection_service.dart';

/// Encryption service for the Drift database.
///
/// Default: [StubEncryptionService] (no encryption). Override in
/// main.dart with [SqlcipherEncryptionService] for production.
final encryptionServiceProvider = Provider<IEncryptionService>(
  (ref) => throw UnimplementedError(
    'encryptionServiceProvider must be overridden in ProviderScope. '
    'Use StubEncryptionService for tests/debug, '
    'SqlcipherEncryptionService for production.',
  ),
);

/// Secure storage for sensitive app secrets (API keys, tokens).
///
/// Default: [StubSecureStorageService] (in-memory). Override in
/// main.dart with [FlutterSecureStorageService] for production.
final secureStorageServiceProvider = Provider<ISecureStorageService>(
  (ref) => throw UnimplementedError(
    'secureStorageServiceProvider must be overridden in ProviderScope. '
    'Use StubSecureStorageService for tests/debug, '
    'FlutterSecureStorageService for production.',
  ),
);

/// Root / jailbreak detection service.
///
/// Default: [StubRootDetectionService] (always returns secure).
/// Override in main.dart with the platform-specific implementation.
final rootDetectionServiceProvider = Provider<IRootDetectionService>(
  (ref) => throw UnimplementedError(
    'rootDetectionServiceProvider must be overridden in ProviderScope. '
    'Use StubRootDetectionService for tests/debug, '
    'PlayIntegrityRootDetectionService (Android) for production.',
  ),
);

/// Convenience: combined security initialization check. Returns true
/// if the device is safe to access financial data.
final deviceIsSecureProvider = FutureProvider<bool>((ref) async {
  final detector = ref.watch(rootDetectionServiceProvider);
  final result = await detector.checkDeviceSecurity();
  return result.isSecure;
});

/// Convenience: migrate OpenRouter API key from Hive (plaintext) to
/// secure storage on first launch of Phase 5.
///
/// This provider runs once at app startup. If the key exists in
/// [SettingsService] but not in [ISecureStorageService], it copies
/// it across and deletes the Hive copy. Subsequent calls are no-ops.
final migrateApiKeysToSecureStorageProvider = FutureProvider<void>((ref) async {
  final secureStorage = ref.watch(secureStorageServiceProvider);
  final settings = ref.watch(settingsServiceProvider);

  final existingSecure = await secureStorage.read(SecureStorageKeys.openRouterApiKey);
  if (existingSecure != null) return; // already migrated

  final legacyKey = settings.openRouterApiKey;
  if (legacyKey.isEmpty) return; // nothing to migrate

  await secureStorage.write(SecureStorageKeys.openRouterApiKey, legacyKey);
  // Wipe the plaintext copy from Hive.
  settings.openRouterApiKey = '';
});
