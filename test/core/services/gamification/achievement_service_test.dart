import 'package:flutter_test/flutter_test.dart';
import 'package:piggyvault/core/services/gamification/achievement_service.dart';
import 'package:piggyvault/data/database.dart';

import '../../../helpers/test_database.dart';

void main() {
  const svc = AchievementService();

  group('AchievementService.validateRewards', () {
    late AppDatabase db;

    setUp(() async {
      db = buildTestDatabase();
      await seedCanonicalGoals(db);
      // Goal A is 50% accumulated → halfway_ps5 should fire.
      final goalA = await db.getGoalById('goal_a');
      if (goalA != null) {
        await db.updateGoal(goalA.copyWith(
          currentAmount: goalA.targetAmount ~/ 2,
        ));
      }
    });

    tearDown(() async => db.close());

    test('first_step always unlocks on first call', () async {
      final unlocked = await svc.validateRewards(
        db: db,
        newStreak: 1,
        totalSavedCents: 100,
        depositAmountCents: 100,
        totalDepositsCount: 1,
        depositsToday: 1,
        currentLevel: 1,
        freezeUsed: false,
        goalAPercent: 50.0,
        now: DateTime(2026, 7, 10),
        unlockedIds: const {},
      );
      final ids = unlocked.map((r) => r.id).toSet();
      expect(ids, contains('first_step'));
    });

    test('cyber_saver_3 unlocks when streak >= 3', () async {
      final unlocked = await svc.validateRewards(
        db: db,
        newStreak: 3,
        totalSavedCents: 100,
        depositAmountCents: 100,
        totalDepositsCount: 3,
        depositsToday: 1,
        currentLevel: 1,
        freezeUsed: false,
        goalAPercent: 50.0,
        now: DateTime(2026, 7, 10),
        unlockedIds: const {},
      );
      final ids = unlocked.map((r) => r.id).toSet();
      expect(ids, contains('cyber_saver_3'));
    });

    test('halfway_ps5 unlocks when goalA >= 50%', () async {
      final unlocked = await svc.validateRewards(
        db: db,
        newStreak: 1,
        totalSavedCents: 0,
        depositAmountCents: 0,
        totalDepositsCount: 1,
        depositsToday: 1,
        currentLevel: 1,
        freezeUsed: false,
        goalAPercent: 50.0,
        now: DateTime(2026, 7, 10),
        unlockedIds: const {},
      );
      final ids = unlocked.map((r) => r.id).toSet();
      expect(ids, contains('halfway_ps5'));
    });

    test('does NOT re-unlock already-unlocked achievements', () async {
      // Pre-seed: first_step already unlocked.
      await db.unlockAchievement('first_step');
      final unlocked = await svc.validateRewards(
        db: db,
        newStreak: 1,
        totalSavedCents: 0,
        depositAmountCents: 0,
        totalDepositsCount: 1,
        depositsToday: 1,
        currentLevel: 1,
        freezeUsed: false,
        goalAPercent: 50.0,
        now: DateTime(2026, 7, 10),
        unlockedIds: const {'first_step'},
      );
      expect(unlocked.any((r) => r.id == 'first_step'), isFalse);
    });

    test('centurion requires >= 10000 cents', () async {
      final small = await svc.validateRewards(
        db: db,
        newStreak: 1,
        totalSavedCents: 0,
        depositAmountCents: 9999,
        totalDepositsCount: 1,
        depositsToday: 1,
        currentLevel: 1,
        freezeUsed: false,
        goalAPercent: 50.0,
        now: DateTime(2026, 7, 10),
        unlockedIds: const {},
      );
      expect(small.any((r) => r.id == 'centurion'), isFalse);

      final big = await svc.validateRewards(
        db: db,
        newStreak: 1,
        totalSavedCents: 0,
        depositAmountCents: 10000,
        totalDepositsCount: 1,
        depositsToday: 1,
        currentLevel: 1,
        freezeUsed: false,
        goalAPercent: 50.0,
        now: DateTime(2026, 7, 10),
        unlockedIds: const {},
      );
      expect(big.any((r) => r.id == 'centurion'), isTrue);
    });

    test('split_master requires exactly 50.0%', () async {
      final unlocked = await svc.validateRewards(
        db: db,
        newStreak: 1,
        totalSavedCents: 0,
        depositAmountCents: 0,
        totalDepositsCount: 1,
        depositsToday: 1,
        currentLevel: 1,
        freezeUsed: false,
        goalAPercent: 60.0, // not 50
        now: DateTime(2026, 7, 10),
        unlockedIds: const {},
      );
      expect(unlocked.any((r) => r.id == 'split_master'), isFalse);
    });
  });

  group('Static facade', () {
    test('validateRewardsStatic matches instance method', () async {
      final db = buildTestDatabase();
      await seedCanonicalGoals(db);
      addTearDown(() => db.close());

      final instanceResult = await svc.validateRewards(
        db: db,
        newStreak: 7,
        totalSavedCents: 0,
        depositAmountCents: 0,
        totalDepositsCount: 7,
        depositsToday: 1,
        currentLevel: 1,
        freezeUsed: false,
        goalAPercent: 50.0,
        now: DateTime(2026, 7, 10),
        unlockedIds: const {},
      );

      // Reset DB to compare static facade on a fresh state.
      await db.close();
      final db2 = buildTestDatabase();
      await seedCanonicalGoals(db2);
      addTearDown(() => db2.close());

      final staticResult = await AchievementService.validateRewardsStatic(
        db: db2,
        newStreak: 7,
        totalSavedCents: 0,
        depositAmountCents: 0,
        totalDepositsCount: 7,
        depositsToday: 1,
        currentLevel: 1,
        freezeUsed: false,
        goalAPercent: 50.0,
        now: DateTime(2026, 7, 10),
        unlockedIds: const {},
      );

      expect(staticResult.map((r) => r.id).toSet(),
          instanceResult.map((r) => r.id).toSet());
    });
  });
}
