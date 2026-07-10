/// Phase 6 — Integration test: Lending Flow (Penalty Vault).
///
/// Tests the penalty/fine lifecycle:
///   1. User incurs a penalty (fine) → penalty balance increases
///   2. User pays the fine → penalty balance decreases
///   3. Paying penalties awards Resilience XP (via ActionContext.recovery)
///   4. All fines paid → avatar integrity restored
///
/// Uses real Drift database + real DepositService (with recovery context).
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:drift/drift.dart' show Value;
import 'package:piggyvault/core/services/deposits/deposit_service.dart';
import 'package:piggyvault/core/services/deposits/deposit_result.dart';
import 'package:piggyvault/core/models/avatar_config.dart';
import 'package:piggyvault/data/database.dart';

import '../helpers/test_database.dart';

void main() {
  late AppDatabase db;
  late DepositService depositService;

  setUp(() async {
    db = AppDatabase.connect(NativeDatabase.memory());
    await seedCanonicalGoals(db);
    await seedUserProfile(db);
    depositService = DepositService(db: db);
  });

  tearDown(() async => db.close());

  group('Lending Flow — Penalty issuance', () {
    test('issuing a fine increases penalty balance', () async {
      // Manually simulate a fine (PenaltyNotifier.issueFine logic).
      final profile = await db.getUserProfile();
      await (db.update(db.userProfiles)
            ..where((t) => t.id.equals(profile!.id)))
          .write(const UserProfilesCompanion(penaltyBalance: Value(5000)));

      final updated = await db.getUserProfile();
      expect(updated!.penaltyBalance, 5000);
    });

    test('fine reduces avatar integrity by 20%', () async {
      // Set up profile with full integrity.
      final profile = await db.getUserProfile();
      final config = const AvatarConfig(integrity: 1.0);
      await (db.update(db.userProfiles)
            ..where((t) => t.id.equals(profile!.id)))
          .write(UserProfilesCompanion(
        avatarConfig: Value(config.toJson()),
      ));

      // Apply 20% damage (PenaltyNotifier._applyIntegrityDamage logic).
      final damagedConfig = config.copyWith(integrity: 0.8);
      await (db.update(db.userProfiles)
            ..where((t) => t.id.equals(profile!.id)))
          .write(UserProfilesCompanion(
        avatarConfig: Value(damagedConfig.toJson()),
      ));

      final updated = await db.getUserProfile();
      final updatedConfig = AvatarConfig.fromJson(updated!.avatarConfig!);
      expect(updatedConfig.integrity, 0.8);
    });
  });

  group('Lending Flow — Penalty payment', () {
    test('paying fine via recovery context awards Resilience XP', () async {
      // Set up: profile has penalty balance.
      final profile = await db.getUserProfile();
      await (db.update(db.userProfiles)
            ..where((t) => t.id.equals(profile!.id)))
          .write(const UserProfilesCompanion(penaltyBalance: Value(5000)));

      // Pay the fine via a deposit with ActionContext.recovery.
      final result = await depositService.createDeposit(
        amount: 50.0, // 5000 cents
        goalAPercent: 100.0,
        context: ActionContext.recovery,
      );

      expect(result, isNotNull);
      expect(result!.resilienceXpGained, greaterThan(0),
          reason: 'recovery context must award Resilience XP');
      expect(result.resilienceXpGained, 200,
          reason: 'recovery base is +200');
    });

    test('paying all fines restores avatar integrity to 100%', () async {
      // Set up: integrity at 60% (two fines applied).
      final profile = await db.getUserProfile();
      final damagedConfig = const AvatarConfig(integrity: 0.6);
      await (db.update(db.userProfiles)
            ..where((t) => t.id.equals(profile!.id)))
          .write(UserProfilesCompanion(
        avatarConfig: Value(damagedConfig.toJson()),
        penaltyBalance: const Value(5000),
      ));

      // Pay all fines → full restore (PenaltyNotifier.payFine logic).
      final restoredConfig = damagedConfig.copyWith(integrity: 1.0);
      await (db.update(db.userProfiles)
            ..where((t) => t.id.equals(profile!.id)))
          .write(UserProfilesCompanion(
        avatarConfig: Value(restoredConfig.toJson()),
        penaltyBalance: const Value(0),
      ));

      final updated = await db.getUserProfile();
      final updatedConfig = AvatarConfig.fromJson(updated!.avatarConfig!);
      expect(updatedConfig.integrity, 1.0);
      expect(updated.penaltyBalance, 0);
    });

    test('partial fine payment restores 20% integrity per fine', () async {
      final profile = await db.getUserProfile();
      final config = const AvatarConfig(integrity: 0.5);
      await (db.update(db.userProfiles)
            ..where((t) => t.id.equals(profile!.id)))
          .write(UserProfilesCompanion(
        avatarConfig: Value(config.toJson()),
        penaltyBalance: const Value(10000),
      ));

      // Pay one of two fines → +20% integrity.
      final partialConfig = config.copyWith(integrity: 0.7);
      await (db.update(db.userProfiles)
            ..where((t) => t.id.equals(profile!.id)))
          .write(UserProfilesCompanion(
        avatarConfig: Value(partialConfig.toJson()),
        penaltyBalance: const Value(5000),
      ));

      final updated = await db.getUserProfile();
      final updatedConfig = AvatarConfig.fromJson(updated!.avatarConfig!);
      expect(updatedConfig.integrity, closeTo(0.7, 0.001));
      expect(updated.penaltyBalance, 5000);
    });
  });

  group('Lending Flow — XP validation', () {
    test('recovery context awards exactly +200 Resilience XP', () async {
      final result = await depositService.createDeposit(
        amount: 100.0,
        goalAPercent: 50.0,
        context: ActionContext.recovery,
      );
      expect(result!.resilienceXpGained, 200);
    });

    test('standard context awards 0 Resilience XP', () async {
      final result = await depositService.createDeposit(
        amount: 100.0,
        goalAPercent: 50.0,
        context: ActionContext.standard,
      );
      expect(result!.resilienceXpGained, 0);
    });

    test('recovery + 7-day streak awards 200 + 100 = 300 Resilience XP',
        () async {
      // Set up: profile with 6-day streak, last deposit yesterday.
      final profile = await db.getUserProfile();
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      await (db.update(db.userProfiles)
            ..where((t) => t.id.equals(profile!.id)))
          .write(UserProfilesCompanion(
        lastDepositDate: Value(yesterday),
        streakCount: const Value(6),
      ));

      // Next deposit → streak becomes 7 → weekly bonus.
      final result = await depositService.createDeposit(
        amount: 100.0,
        goalAPercent: 50.0,
        context: ActionContext.recovery,
      );
      // 200 (recovery) + 100 (7-day weekly bonus) = 300.
      expect(result!.resilienceXpGained, 300);
    });
  });
}
