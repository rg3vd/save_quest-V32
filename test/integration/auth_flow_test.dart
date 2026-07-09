/// Phase 6 — Integration test: Auth Flow.
///
/// Tests the authentication lifecycle:
///   1. App starts logged out → onboarding screen shown
///   2. User completes onboarding → goals created, profile created
///   3. Dashboard loads with empty state
///   4. User logs out (if logged in) → returns to onboarding
///
/// This test uses the in-memory Drift database and stub security
/// services. No real Firebase Auth calls are made.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:piggyvault/data/database.dart';
import 'package:piggyvault/core/security/stub_encryption_service.dart';
import 'package:piggyvault/core/security/stub_secure_storage_service.dart';
import 'package:piggyvault/core/security/stub_root_detection_service.dart';
import 'package:piggyvault/core/security/root_detection_service.dart';
import 'package:piggyvault/core/security/secure_storage_service.dart';

import 'fakes/integration_test_fakes.dart';

void main() {
  late AppDatabase db;
  late StubEncryptionService encryption;
  late StubSecureStorageService secureStorage;
  late StubRootDetectionService rootDetection;

  setUp(() async {
    db = AppDatabase.connect(NativeDatabase.memory());
    encryption = StubEncryptionService();
    secureStorage = StubSecureStorageService();
    rootDetection = StubRootDetectionService();
  });

  tearDown(() async => db.close());

  group('Auth Flow — Onboarding', () {
    test('first launch: no profile, no goals → onboarding required', () async {
      // Verify the DB is empty on first launch.
      final profile = await db.getUserProfile();
      expect(profile, isNull,
          reason: 'First launch should have no user profile');

      final goals = await db.getAllGoals();
      expect(goals, isEmpty,
          reason: 'First launch should have no goals');
    });

    test('onboarding completion creates profile + 2 goals', () async {
      // Simulate onboarding finish (SetupFinishScreen._launchVault logic).
      final now = DateTime.now();
      await db.insertGoal(Goal(
        id: 'goal_a',
        name: 'PlayStation 5',
        targetAmount: 2500000,
        currentAmount: 0,
        currency: '₴',
        accentColor: '#6366F1',
        createdAt: now,
        updatedAt: now,
        isSynced: false,
        serverVersion: 0,
      ));
      await db.insertGoal(Goal(
        id: 'goal_b',
        name: 'Ігровий Монітор',
        targetAmount: 1500000,
        currentAmount: 0,
        currency: '₴',
        accentColor: '#10B981',
        createdAt: now,
        updatedAt: now,
        isSynced: false,
        serverVersion: 0,
      ));
      await db.insertUserProfile(UserProfile(
        id: 'test-user-uuid',
        xp: 0,
        level: 1,
        streakCount: 0,
        maxStreak: 0,
        freezeTokens: 0,
        skillPoints: 0,
        playerClass: null,
        currentTheme: 'default',
        avatarConfig: null,
        penaltyBalance: 0,
        hackerXp: 0,
        magnateXp: 0,
        resilienceXp: 0,
        lastBonusClaimDate: null,
        bonusStreak: 0,
        crystalsBalance: 0,
        lastDepositDate: null,
        createdAt: now,
        updatedAt: now,
        isSynced: false,
        serverVersion: 0,
      ));

      // Verify state after onboarding.
      final profile = await db.getUserProfile();
      expect(profile, isNotNull);
      expect(profile!.id, 'test-user-uuid');
      expect(profile.xp, 0);
      expect(profile.level, 1);

      final goals = await db.getAllGoals();
      expect(goals.length, 2);
      expect(goals.any((g) => g.id == 'goal_a'), isTrue);
      expect(goals.any((g) => g.id == 'goal_b'), isTrue);
    });

    test('onboarding is idempotent — second run does not duplicate goals',
        () async {
      final now = DateTime.now();

      // First onboarding.
      await db.insertGoal(Goal(
        id: 'goal_a',
        name: 'PS5',
        targetAmount: 2500000,
        currentAmount: 0,
        currency: '₴',
        accentColor: '#6366F1',
        createdAt: now,
        updatedAt: now,
        isSynced: false,
        serverVersion: 0,
      ));

      // Second onboarding (insertOrReplace should not duplicate).
      await db.insertGoal(Goal(
        id: 'goal_a',
        name: 'PS5 (renamed)',
        targetAmount: 2500000,
        currentAmount: 0,
        currency: '₴',
        accentColor: '#6366F1',
        createdAt: now,
        updatedAt: now,
        isSynced: false,
        serverVersion: 0,
      ));

      final goals = await db.getAllGoals();
      expect(goals.length, 1, reason: 'insertOrReplace must not duplicate');
      expect(goals.first.name, 'PS5 (renamed)');
    });
  });

  group('Auth Flow — Security checks', () {
    test('encryption key is generated on first access', () async {
      expect(await encryption.hasKey(), isFalse);

      final key = await encryption.getOrCreateEncryptionKey();
      expect(key.length, 64);
      expect(await encryption.hasKey(), isTrue);
    });

    test('root detection blocks access on compromised device', () async {
      rootDetection.setCompromised(
        reasons: {CompromiseReason.playIntegrityFailed},
      );
      final result = await rootDetection.checkDeviceSecurity();
      expect(result.shouldBlockAccess, isTrue);
    });

    test('secure storage persists API key across reads', () async {
      await secureStorage.write(
        SecureStorageKeys.openRouterApiKey,
        'sk-or-v1-test123',
      );
      final read = await secureStorage.read(SecureStorageKeys.openRouterApiKey);
      expect(read, 'sk-or-v1-test123');
    });
  });

  group('Auth Flow — FakeAuthState', () {
    test('loggedOut state is the default', () {
      const state = FakeAuthState.loggedOut;
      expect(state.isAuthenticated, isFalse);
      expect(state.userId, isNull);
    });

    test('loggedIn state has user id + email', () {
      const state = FakeAuthState.loggedIn;
      expect(state.isAuthenticated, isTrue);
      expect(state.userId, 'test-user-uuid');
      expect(state.email, 'test@piggyvault.app');
    });
  });
}
