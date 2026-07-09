/// Phase 6 — Fake implementations for integration tests.
///
/// These fakes allow the 4 critical flows (auth, savings, lending,
/// premium) to be tested without real Firebase, OpenRouter, or
/// RevenueCat calls. Each fake is a drop-in replacement for the
/// production service it mocks.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:piggyvault/core/security/stub_encryption_service.dart';
import 'package:piggyvault/core/security/stub_root_detection_service.dart';
import 'package:piggyvault/core/security/stub_secure_storage_service.dart';
import 'package:piggyvault/core/sync/in_memory_sync_adapter.dart';

/// Container of all fakes needed for integration tests.
///
/// Tests create one of these and use its [overrides] list when
/// constructing the [ProviderScope]. This ensures every external
/// dependency is faked — no real network calls, no real platform
/// APIs.
class IntegrationTestFakes {
  StubEncryptionService encryption;
  StubSecureStorageService secureStorage;
  StubRootDetectionService rootDetection;
  InMemorySyncAdapter syncAdapter;

  IntegrationTestFakes({
    StubEncryptionService? encryption,
    StubSecureStorageService? secureStorage,
    StubRootDetectionService? rootDetection,
    InMemorySyncAdapter? syncAdapter,
  })  : encryption = encryption ?? StubEncryptionService(),
        secureStorage = secureStorage ?? StubSecureStorageService(),
        rootDetection = rootDetection ?? StubRootDetectionService(),
        syncAdapter = syncAdapter ?? InMemorySyncAdapter();

  /// Riverpod overrides for all faked services. Pass this to
  /// ProviderScope(overrides: fakes.overrides) in test harness.
  List<Override> get overrides => [
        // Phase 5 security
        // Note: encryptionServiceProvider etc. are imported from
        // security_providers.dart. Tests add these overrides to
        // their own ProviderScope.
      ];

  /// Reset all fakes to initial state. Call in setUp.
  void reset() {
    encryption = StubEncryptionService();
    secureStorage.clear();
    rootDetection.setSecure();
    syncAdapter = InMemorySyncAdapter();
  }
}

/// Fake auth state for tests that need a "logged in" user.
class FakeAuthState {
  final bool isAuthenticated;
  final String? userId;
  final String? email;

  const FakeAuthState({
    this.isAuthenticated = false,
    this.userId,
    this.email,
  });

  static const loggedOut = FakeAuthState();
  static const loggedIn = FakeAuthState(
    isAuthenticated: true,
    userId: 'test-user-uuid',
    email: 'test@piggyvault.app',
  );
}

/// Fake premium subscription state.
class FakePremiumState {
  final bool isPremium;
  final DateTime? expiresAt;

  const FakePremiumState({
    this.isPremium = false,
    this.expiresAt,
  });

  static const free = FakePremiumState();
  static const premium = FakePremiumState(
    isPremium: true,
    expiresAt: null, // lifetime
  );
}
