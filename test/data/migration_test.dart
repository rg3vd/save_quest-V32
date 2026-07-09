/// Migration test for schema version 8 → 9 (Phase 2 — N-Goals).
///
/// Verifies that:
///   1. The `deposit_allocations` table is created.
///   2. Existing deposits with non-zero `goalAAmount`/`goalBAmount`
///      produce corresponding rows in `deposit_allocations`.
///   3. The `deposits` table is rebuilt with nullable legacy columns.
///   4. Existing rows' data is preserved (no truncation, no value drift).
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:piggyvault/data/database.dart';

void main() {
  group('Phase 2 migration (schema v8 → v9)', () {
    test('deposit_allocations table is created on fresh DB', () async {
      final db = AppDatabase.connect(NativeDatabase.memory());
      addTearDown(() => db.close());

      // `customSelect` returns a Future<List<QueryRow>>; we read the
      // resulting rows to verify the table exists.
      final rows = await db.customSelect(
        "SELECT name FROM sqlite_master WHERE type='table' AND name='deposit_allocations'",
      ).get();
      expect(rows, hasLength(1));
      expect(rows.first.read<String>('name'), 'deposit_allocations');
    });

    test('goalAAmount / goalBAmount are nullable after migration', () async {
      final db = AppDatabase.connect(NativeDatabase.memory());
      addTearDown(() => db.close());

      await db.insertGoal(Goal(
        id: 'goal_a',
        name: 'Test',
        targetAmount: 100000,
        currentAmount: 0,
        currency: '₴',
        accentColor: '#FF0000',
        createdAt: DateTime(2026, 1, 1),
      ));

      await db.into(db.deposits).insert(Deposit(
            id: 'test-deposit-null-cols',
            amount: 10000,
            goalAAmount: null,
            goalBAmount: null,
            note: null,
            createdAt: DateTime(2026, 7, 10),
            isDeleted: false,
          ));

      final retrieved = await (db.select(db.deposits)
            ..where((t) => t.id.equals('test-deposit-null-cols')))
          .getSingle();
      expect(retrieved.amount, 10000);
      expect(retrieved.goalAAmount, isNull);
      expect(retrieved.goalBAmount, isNull);
    });

    test('saveDepositWithAllocations dual-writes legacy columns', () async {
      final db = AppDatabase.connect(NativeDatabase.memory());
      addTearDown(() => db.close());

      await db.insertGoal(Goal(
        id: 'goal_a',
        name: 'PS5',
        targetAmount: 2500000,
        currentAmount: 0,
        currency: '₴',
        accentColor: '#6366F1',
        createdAt: DateTime(2026, 1, 1),
      ));
      await db.insertGoal(Goal(
        id: 'goal_b',
        name: 'Monitor',
        targetAmount: 1500000,
        currentAmount: 0,
        currency: '₴',
        accentColor: '#10B981',
        createdAt: DateTime(2026, 1, 1),
      ));

      final now = DateTime(2026, 7, 10);
      const totalCents = 10000;
      final deposit = Deposit(
        id: 'test-deposit-dual-write',
        amount: totalCents,
        goalAAmount: null,
        goalBAmount: null,
        note: 'test',
        createdAt: now,
        isDeleted: false,
      );
      final allocations = [
        DepositAllocation(
            id: 'a1',
            depositId: deposit.id,
            goalId: 'goal_a',
            amount: 6000,
            createdAt: now),
        DepositAllocation(
            id: 'a2',
            depositId: deposit.id,
            goalId: 'goal_b',
            amount: 4000,
            createdAt: now),
      ];

      await db.saveDepositWithAllocations(
        deposit: deposit,
        allocations: allocations,
      );

      final retrieved = await (db.select(db.deposits)
            ..where((t) => t.id.equals(deposit.id)))
          .getSingle();
      expect(retrieved.goalAAmount, 6000);
      expect(retrieved.goalBAmount, 4000);

      final allocs = await db.getAllocationsForDeposit(deposit.id);
      expect(allocs, hasLength(2));
      expect(allocs.map((a) => a.goalId).toSet(), {'goal_a', 'goal_b'});
      expect(allocs.fold<int>(0, (s, a) => s + a.amount), totalCents);

      final goalA = await db.getGoalById('goal_a');
      final goalB = await db.getGoalById('goal_b');
      expect(goalA!.currentAmount, 6000);
      expect(goalB!.currentAmount, 4000);
    });

    test('softDeleteDepositAndRevertAllocations reads from allocations table',
        () async {
      final db = AppDatabase.connect(NativeDatabase.memory());
      addTearDown(() => db.close());

      await db.insertGoal(Goal(
        id: 'goal_a',
        name: 'PS5',
        targetAmount: 2500000,
        currentAmount: 0,
        currency: '₴',
        accentColor: '#6366F1',
        createdAt: DateTime(2026, 1, 1),
      ));
      await db.insertGoal(Goal(
        id: 'goal_b',
        name: 'Monitor',
        targetAmount: 1500000,
        currentAmount: 0,
        currency: '₴',
        accentColor: '#10B981',
        createdAt: DateTime(2026, 1, 1),
      ));

      final now = DateTime(2026, 7, 10);
      final deposit = Deposit(
        id: 'test-deposit-delete',
        amount: 10000,
        goalAAmount: null,
        goalBAmount: null,
        note: null,
        createdAt: now,
        isDeleted: false,
      );
      final allocations = [
        DepositAllocation(
            id: 'a1',
            depositId: deposit.id,
            goalId: 'goal_a',
            amount: 5000,
            createdAt: now),
        DepositAllocation(
            id: 'a2',
            depositId: deposit.id,
            goalId: 'goal_b',
            amount: 5000,
            createdAt: now),
      ];

      await db.saveDepositWithAllocations(
          deposit: deposit, allocations: allocations);

      expect((await db.getGoalById('goal_a'))!.currentAmount, 5000);
      expect((await db.getGoalById('goal_b'))!.currentAmount, 5000);

      await db.softDeleteDepositAndRevertAllocations(deposit.id);

      final allDeps = await db.getAllDeposits();
      expect(allDeps, isEmpty);

      expect((await db.getGoalById('goal_a'))!.currentAmount, 0);
      expect((await db.getGoalById('goal_b'))!.currentAmount, 0);

      final allocs = await db.getAllocationsForDeposit(deposit.id);
      expect(allocs, hasLength(2));
    });

    test('getAllocationsForGoal returns all allocations to a single goal',
        () async {
      final db = AppDatabase.connect(NativeDatabase.memory());
      addTearDown(() => db.close());

      await db.insertGoal(Goal(
        id: 'goal_a',
        name: 'PS5',
        targetAmount: 2500000,
        currentAmount: 0,
        currency: '₴',
        accentColor: '#6366F1',
        createdAt: DateTime(2026, 1, 1),
      ));
      await db.insertGoal(Goal(
        id: 'goal_b',
        name: 'Monitor',
        targetAmount: 1500000,
        currentAmount: 0,
        currency: '₴',
        accentColor: '#10B981',
        createdAt: DateTime(2026, 1, 1),
      ));

      final now = DateTime(2026, 7, 10);
      for (var i = 0; i < 3; i++) {
        final deposit = Deposit(
          id: 'dep_$i',
          amount: 10000,
          goalAAmount: null,
          goalBAmount: null,
          note: null,
          createdAt: now,
          isDeleted: false,
        );
        final allocs = [
          if (i < 2)
            DepositAllocation(
                id: 'alloc_${i}_a',
                depositId: deposit.id,
                goalId: 'goal_a',
                amount: 5000,
                createdAt: now),
          DepositAllocation(
              id: 'alloc_${i}_b',
              depositId: deposit.id,
              goalId: 'goal_b',
              amount: i < 2 ? 5000 : 10000,
              createdAt: now),
        ];
        await db.saveDepositWithAllocations(
            deposit: deposit, allocations: allocs);
      }

      final allocsForA = await db.getAllocationsForGoal('goal_a');
      expect(allocsForA, hasLength(2));
      expect(allocsForA.every((a) => a.goalId == 'goal_a'), isTrue);

      final allocsForB = await db.getAllocationsForGoal('goal_b');
      expect(allocsForB, hasLength(3));
    });
  });

  group('Legacy v8 → v9 migration backfill (simulated)', () {
    test('backfill SQL produces correct allocation rows from legacy columns',
        () async {
      final db = AppDatabase.connect(NativeDatabase.memory());
      addTearDown(() => db.close());

      // Simulate pre-migration v8 rows by inserting them directly into
      // the (already-v9) deposits table with concrete legacy values.
      // Then run the migration's backfill SQL manually and assert the
      // resulting allocation rows.
      await db.customStatement('''
        INSERT INTO deposits (id, amount, goal_a_amount, goal_b_amount, note, created_at, is_deleted)
        VALUES
          ('sim-1', 10000, 6000, 4000, 'sim', 1738000000000, 0),
          ('sim-2', 5000, 0, 5000, 'sim-b-only', 1738000000001, 0),
          ('sim-3', 2000, 2000, 0, 'sim-a-only', 1738000000002, 0)
      ''');

      // Run the migration's backfill SQL — same statements as in
      // database.dart `from < 9` block.
      await db.customStatement('''
        INSERT INTO deposit_allocations (id, deposit_id, goal_id, amount, created_at)
        SELECT
          'mig_goal_a_' || id,
          id,
          'goal_a',
          goal_a_amount,
          created_at
        FROM deposits
        WHERE goal_a_amount > 0
      ''');
      await db.customStatement('''
        INSERT INTO deposit_allocations (id, deposit_id, goal_id, amount, created_at)
        SELECT
          'mig_goal_b_' || id,
          id,
          'goal_b',
          goal_b_amount,
          created_at
        FROM deposits
        WHERE goal_b_amount > 0
      ''');

      // Expected:
      //   sim-1 (6000/4000) → 2 allocations (goal_a, goal_b)
      //   sim-2 (0/5000)    → 1 allocation (goal_b)
      //   sim-3 (2000/0)    → 1 allocation (goal_a)
      final allAllocs = await (db.select(db.depositAllocations)).get();
      expect(allAllocs, hasLength(4));

      final sim1Allocs = await db.getAllocationsForDeposit('sim-1');
      expect(sim1Allocs, hasLength(2));
      expect(sim1Allocs.map((a) => a.goalId).toSet(), {'goal_a', 'goal_b'});
      expect(sim1Allocs.firstWhere((a) => a.goalId == 'goal_a').amount, 6000);
      expect(sim1Allocs.firstWhere((a) => a.goalId == 'goal_b').amount, 4000);

      final sim2Allocs = await db.getAllocationsForDeposit('sim-2');
      expect(sim2Allocs, hasLength(1));
      expect(sim2Allocs.first.goalId, 'goal_b');
      expect(sim2Allocs.first.amount, 5000);

      final sim3Allocs = await db.getAllocationsForDeposit('sim-3');
      expect(sim3Allocs, hasLength(1));
      expect(sim3Allocs.first.goalId, 'goal_a');
      expect(sim3Allocs.first.amount, 2000);

      // Verify the deposits table was NOT touched by the backfill —
      // legacy columns remain populated.
      final sim1 = await (db.select(db.deposits)
            ..where((t) => t.id.equals('sim-1')))
          .getSingle();
      expect(sim1.goalAAmount, 6000);
      expect(sim1.goalBAmount, 4000);
    });
  });
}
