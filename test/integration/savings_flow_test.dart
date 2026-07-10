/// Phase 6 — Integration test: Savings Flow.
///
/// Tests the core savings lifecycle:
///   1. User creates a goal (target amount)
///   2. User adds a contribution (deposit with allocation)
///   3. Goal progress is updated
///   4. User adds another contribution → progress increases
///   5. Goal completes when target is reached
///
/// Uses real Drift database (in-memory) + real DepositService.
/// No external API calls.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:drift/drift.dart' show Value, UserProfilesCompanion;
import 'package:piggyvault/core/services/deposits/allocation_params.dart';
import 'package:piggyvault/core/services/deposits/deposit_service.dart';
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

  group('Savings Flow — Goal creation', () {
    test('user creates a goal with target amount', () async {
      final now = DateTime(2026, 7, 10);
      await db.insertGoal(Goal(
        id: 'goal_vacation',
        name: 'Vacation Fund',
        targetAmount: 5000000, // 50 000 UAH
        currentAmount: 0,
        currency: '₴',
        accentColor: '#F59E0B',
        createdAt: now,
        updatedAt: now,
        isSynced: false,
        serverVersion: 0,
      ));

      final goal = await db.getGoalById('goal_vacation');
      expect(goal, isNotNull);
      expect(goal!.name, 'Vacation Fund');
      expect(goal.targetAmount, 5000000);
      expect(goal.currentAmount, 0);
    });
  });

  group('Savings Flow — Single contribution', () {
    test('user deposits 100 UAH split 50/50 → both goals progress', () async {
      final result = await depositService.createDeposit(
        amount: 100.0,
        goalAPercent: 50.0,
        note: 'First deposit',
      );

      expect(result, isNotNull);
      expect(result!.deposit.amount, 10000);

      // Verify goal balances.
      final goalA = await db.getGoalById('goal_a');
      final goalB = await db.getGoalById('goal_b');
      expect(goalA!.currentAmount, 5000);
      expect(goalB!.currentAmount, 5000);
    });

    test('deposit awards XP and updates user level', () async {
      final initialProfile = await db.getUserProfile();
      expect(initialProfile!.xp, 0);

      await depositService.createDeposit(
        amount: 100.0,
        goalAPercent: 50.0,
      );

      final updatedProfile = await db.getUserProfile();
      expect(updatedProfile!.xp, greaterThan(0));
      expect(updatedProfile.streakCount, 1, reason: 'first deposit → streak 1');
    });
  });

  group('Savings Flow — Multiple contributions', () {
    test('three deposits accumulate goal balance', () async {
      // Deposit 1: 100 UAH → 5000/5000 split.
      await depositService.createDeposit(
        amount: 100.0,
        goalAPercent: 50.0,
      );
      // Deposit 2: 200 UAH → 10000/10000 split.
      await depositService.createDeposit(
        amount: 200.0,
        goalAPercent: 50.0,
      );
      // Deposit 3: 50 UAH → 100% to goal_a.
      await depositService.createDeposit(
        amount: 50.0,
        goalAPercent: 100.0,
      );

      final goalA = await db.getGoalById('goal_a');
      final goalB = await db.getGoalById('goal_b');
      expect(goalA!.currentAmount, 5000 + 10000 + 5000); // = 20000
      expect(goalB!.currentAmount, 5000 + 10000); // = 15000

      // Total deposits = 3.
      final allDeposits = await db.getAllDeposits();
      expect(allDeposits.length, 3);
    });

    test('streak increments across consecutive days (simulated)', () async {
      // Day 1 deposit.
      await depositService.createDeposit(
        amount: 100.0,
        goalAPercent: 50.0,
      );
      var profile = await db.getUserProfile();
      expect(profile!.streakCount, 1);

      // Manually set lastDepositDate to yesterday to simulate next-day deposit.
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      await (db.update(db.userProfiles)
            ..where((t) => t.id.equals(profile!.id)))
          .write(UserProfilesCompanion(lastDepositDate: Value(yesterday)));

      // Day 2 deposit → streak should be 2.
      await depositService.createDeposit(
        amount: 100.0,
        goalAPercent: 50.0,
      );
      profile = await db.getUserProfile();
      expect(profile!.streakCount, 2);
    });
  });

  group('Savings Flow — Goal completion', () {
    test('goal reaches 100% when target is met', () async {
      // Goal A target is 2 500 000 cents (25 000 UAH).
      // Deposit 25 000 UAH 100% to goal_a.
      await depositService.createDeposit(
        amount: 25000.0,
        goalAPercent: 100.0,
      );

      final goalA = await db.getGoalById('goal_a');
      expect(goalA!.currentAmount, 2500000);
      expect(goalA.currentAmount >= goalA.targetAmount, isTrue,
          reason: 'goal should be complete');
    });

    test('N-Goals API supports allocating to 3+ goals', () async {
      // Add a third goal.
      final now = DateTime(2026, 7, 10);
      await db.insertGoal(Goal(
        id: 'goal_c',
        name: 'Emergency Fund',
        targetAmount: 1000000,
        currentAmount: 0,
        currency: '₴',
        accentColor: '#EF4444',
        createdAt: now,
        updatedAt: now,
        isSynced: false,
        serverVersion: 0,
      ));

      final result = await depositService.createDepositWithAllocations(
        amount: 300.0,
        allocations: const [
          AllocationParams(goalId: 'goal_a', amountInCents: 10000),
          AllocationParams(goalId: 'goal_b', amountInCents: 10000),
          AllocationParams(goalId: 'goal_c', amountInCents: 10000),
        ],
      );

      expect(result, isNotNull);

      final goalA = await db.getGoalById('goal_a');
      final goalB = await db.getGoalById('goal_b');
      final goalC = await db.getGoalById('goal_c');
      expect(goalA!.currentAmount, 10000);
      expect(goalB!.currentAmount, 10000);
      expect(goalC!.currentAmount, 10000);
    });
  });

  group('Savings Flow — Deposit deletion (24h window)', () {
    test('user can undo deposit within 24h → goal balance reverts', () async {
      final result = await depositService.createDeposit(
        amount: 100.0,
        goalAPercent: 50.0,
      );

      // Verify balance went up.
      var goalA = await db.getGoalById('goal_a');
      expect(goalA!.currentAmount, 5000);

      // Undo.
      final ok = await depositService.deleteDeposit(result!.deposit);
      expect(ok, isTrue);

      // Balance reverted.
      goalA = await db.getGoalById('goal_a');
      expect(goalA!.currentAmount, 0);

      // Deposit is soft-deleted.
      final allDeposits = await db.getAllDeposits();
      expect(allDeposits, isEmpty);
    });

    test('user cannot undo deposit after 24h', () async {
      // Insert a deposit with createdAt = 25h ago.
      final oldDeposit = Deposit(
        id: 'old-deposit',
        amount: 10000,
        goalAAmount: 5000,
        goalBAmount: 5000,
        note: null,
        createdAt: DateTime.now().subtract(const Duration(hours: 25)),
        isDeleted: false,
        updatedAt: DateTime.now().subtract(const Duration(hours: 25)),
        isSynced: false,
        serverVersion: 0,
      );
      await db.insertDeposit(oldDeposit);

      final ok = await depositService.deleteDeposit(oldDeposit);
      expect(ok, isFalse, reason: 'deletion must be refused after 24h');

      // Deposit still present.
      final allDeposits = await db.getAllDeposits();
      expect(allDeposits.length, 1);
    });
  });
}
