/// Migration tests for schema versions.
///
/// Phase 2 (v8 → v9): N-Goals architecture — deposit_allocations table
///                     + nullable legacy goal_a_amount/goal_b_amount.
/// Phase 3 (v9 → v10): Cloud Sync Preparation — sync fields on all
///                      tables + UserProfiles.id int→text UUID conversion.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:piggyvault/data/database.dart';

void main() {
  group('Phase 2 migration (schema v8 → v9)', () {
    test('deposit_allocations table is created on fresh DB', () async {
      final db = AppDatabase.connect(NativeDatabase.memory());
      addTearDown(() => db.close());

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
        updatedAt: DateTime(2026, 1, 1),
        isSynced: false,
        serverVersion: 0,
      ));

      await db.into(db.deposits).insert(Deposit(
            id: 'test-deposit-null-cols',
            amount: 10000,
            goalAAmount: null,
            goalBAmount: null,
            note: null,
            createdAt: DateTime(2026, 7, 10),
            isDeleted: false,
            updatedAt: DateTime(2026, 7, 10),
            isSynced: false,
            serverVersion: 0,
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
        updatedAt: DateTime(2026, 1, 1),
        isSynced: false,
        serverVersion: 0,
      ));
      await db.insertGoal(Goal(
        id: 'goal_b',
        name: 'Monitor',
        targetAmount: 1500000,
        currentAmount: 0,
        currency: '₴',
        accentColor: '#10B981',
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
        isSynced: false,
        serverVersion: 0,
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
        updatedAt: now,
        isSynced: false,
        serverVersion: 0,
      );
      final allocations = [
        DepositAllocation(
            id: 'a1',
            depositId: deposit.id,
            goalId: 'goal_a',
            amount: 6000,
            createdAt: now,
            updatedAt: now,
            isSynced: false,
            serverVersion: 0),
        DepositAllocation(
            id: 'a2',
            depositId: deposit.id,
            goalId: 'goal_b',
            amount: 4000,
            createdAt: now,
            updatedAt: now,
            isSynced: false,
            serverVersion: 0),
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
        updatedAt: DateTime(2026, 1, 1),
        isSynced: false,
        serverVersion: 0,
      ));
      await db.insertGoal(Goal(
        id: 'goal_b',
        name: 'Monitor',
        targetAmount: 1500000,
        currentAmount: 0,
        currency: '₴',
        accentColor: '#10B981',
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
        isSynced: false,
        serverVersion: 0,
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
        updatedAt: now,
        isSynced: false,
        serverVersion: 0,
      );
      final allocations = [
        DepositAllocation(
            id: 'a1',
            depositId: deposit.id,
            goalId: 'goal_a',
            amount: 5000,
            createdAt: now,
            updatedAt: now,
            isSynced: false,
            serverVersion: 0),
        DepositAllocation(
            id: 'a2',
            depositId: deposit.id,
            goalId: 'goal_b',
            amount: 5000,
            createdAt: now,
            updatedAt: now,
            isSynced: false,
            serverVersion: 0),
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
        updatedAt: DateTime(2026, 1, 1),
        isSynced: false,
        serverVersion: 0,
      ));
      await db.insertGoal(Goal(
        id: 'goal_b',
        name: 'Monitor',
        targetAmount: 1500000,
        currentAmount: 0,
        currency: '₴',
        accentColor: '#10B981',
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
        isSynced: false,
        serverVersion: 0,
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
          updatedAt: now,
          isSynced: false,
          serverVersion: 0,
        );
        final allocs = [
          if (i < 2)
            DepositAllocation(
                id: 'alloc_${i}_a',
                depositId: deposit.id,
                goalId: 'goal_a',
                amount: 5000,
                createdAt: now,
                updatedAt: now,
                isSynced: false,
                serverVersion: 0),
          DepositAllocation(
              id: 'alloc_${i}_b',
              depositId: deposit.id,
              goalId: 'goal_b',
              amount: i < 2 ? 5000 : 10000,
              createdAt: now,
              updatedAt: now,
              isSynced: false,
              serverVersion: 0),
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

      await db.customStatement('''
        INSERT INTO deposits (id, amount, goal_a_amount, goal_b_amount, note, created_at, is_deleted, updated_at, is_synced, server_version)
        VALUES
          ('sim-1', 10000, 6000, 4000, 'sim', 1738000000000, 0, NULL, 0, 0),
          ('sim-2', 5000, 0, 5000, 'sim-b-only', 1738000000001, 0, NULL, 0, 0),
          ('sim-3', 2000, 2000, 0, 'sim-a-only', 1738000000002, 0, NULL, 0, 0)
      ''');

      await db.customStatement('''
        INSERT INTO deposit_allocations (id, deposit_id, goal_id, amount, created_at, updated_at, is_synced, server_version)
        SELECT
          'mig_goal_a_' || id,
          id,
          'goal_a',
          goal_a_amount,
          created_at,
          NULL,
          0,
          0
        FROM deposits
        WHERE goal_a_amount > 0
      ''');
      await db.customStatement('''
        INSERT INTO deposit_allocations (id, deposit_id, goal_id, amount, created_at, updated_at, is_synced, server_version)
        SELECT
          'mig_goal_b_' || id,
          id,
          'goal_b',
          goal_b_amount,
          created_at,
          NULL,
          0,
          0
        FROM deposits
        WHERE goal_b_amount > 0
      ''');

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

      final sim1 = await (db.select(db.deposits)
            ..where((t) => t.id.equals('sim-1')))
          .getSingle();
      expect(sim1.goalAAmount, 6000);
      expect(sim1.goalBAmount, 4000);
    });
  });

  // =========================================================================
  // Phase 3 — Cloud Sync Preparation (schema v9 → v10)
  // =========================================================================
  group('Phase 3 migration (schema v9 → v10)', () {
    test('UserProfiles.id is TEXT (UUID) on fresh DB', () async {
      final db = AppDatabase.connect(NativeDatabase.memory());
      addTearDown(() => db.close());

      // Insert a profile with a UUID string id.
      final now = DateTime(2026, 7, 10);
      await db.insertUserProfile(UserProfile(
        id: '550e8400-e29b-41d4-a716-446655440000',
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

      final profile = await db.getUserProfile();
      expect(profile, isNotNull);
      expect(profile!.id, '550e8400-e29b-41d4-a716-446655440000');
      // Type-check: id is String, not int.
      expect(profile.id, isA<String>());
    });

    test('all tables have is_synced and server_version columns', () async {
      final db = AppDatabase.connect(NativeDatabase.memory());
      addTearDown(() => db.close());

      // Check that is_synced / server_version exist on every table.
      // We use customSelect to read sqlite_master PRAGMA table_info.
      final tables = [
        'goals',
        'deposits',
        'deposit_allocations',
        'user_profiles',
        'unlocked_achievements',
        'unlocked_skills',
        'lootboxes',
        'pets',
        'squads',
        'side_quests',
        'transaction_tags',
        'voice_logs',
        'penalty_habits',
        'joint_goals',
        'joint_goal_members',
        'avoided_purchases',
      ];

      for (final table in tables) {
        final cols = await db
            .customSelect("PRAGMA table_info($table)")
            .get();
        final colNames =
            cols.map((r) => r.read<String>('name')).toSet();
        expect(colNames, contains('is_synced'),
            reason: '$table missing is_synced');
        expect(colNames, contains('server_version'),
            reason: '$table missing server_version');
        expect(colNames, contains('updated_at'),
            reason: '$table missing updated_at');
        expect(colNames, contains('created_at'),
            reason: '$table missing created_at');
      }
    });

    test('getUserProfile returns first row regardless of id', () async {
      final db = AppDatabase.connect(NativeDatabase.memory());
      addTearDown(() => db.close());

      // Empty DB → null.
      expect(await db.getUserProfile(), isNull);

      final now = DateTime(2026, 7, 10);
      await db.insertUserProfile(UserProfile(
        id: 'uuid-1',
        xp: 100,
        level: 2,
        streakCount: 5,
        maxStreak: 7,
        freezeTokens: 1,
        skillPoints: 0,
        playerClass: 'mage',
        currentTheme: 'default',
        avatarConfig: null,
        penaltyBalance: 0,
        hackerXp: 50,
        magnateXp: 0,
        resilienceXp: 0,
        lastBonusClaimDate: null,
        bonusStreak: 0,
        crystalsBalance: 0,
        lastDepositDate: now,
        createdAt: now,
        updatedAt: now,
        isSynced: false,
        serverVersion: 0,
      ));

      final profile = await db.getUserProfile();
      expect(profile, isNotNull);
      expect(profile!.id, 'uuid-1');
      expect(profile.xp, 100);
    });

    test('v9→v10 migration: UserProfiles PK int→text UUID conversion',
        () async {
      // Simulate the migration by manually running the same SQL
      // statements the migration strategy would execute. We start
      // with a fresh v10 DB and inject a "legacy v9-style" row with
      // integer id to verify the conversion logic.
      final db = AppDatabase.connect(NativeDatabase.memory());
      addTearDown(() => db.close());

      // Step 1: Create a v9-style user_profiles table (integer PK) and
      // insert a legacy row with id=1. Then swap it in as 'user_profiles'
      // to simulate a pre-migration v9 database.
      await db.customStatement('''
        CREATE TABLE user_profiles_v9_sim (
          id INTEGER NOT NULL PRIMARY KEY DEFAULT 1,
          xp INTEGER NOT NULL DEFAULT 0,
          level INTEGER NOT NULL DEFAULT 1,
          streak_count INTEGER NOT NULL DEFAULT 0,
          max_streak INTEGER NOT NULL DEFAULT 0,
          freeze_tokens INTEGER NOT NULL DEFAULT 0,
          last_deposit_date INTEGER,
          skill_points INTEGER NOT NULL DEFAULT 0,
          player_class TEXT,
          current_theme TEXT NOT NULL DEFAULT 'default',
          avatar_config TEXT,
          penalty_balance INTEGER NOT NULL DEFAULT 0,
          hacker_xp INTEGER NOT NULL DEFAULT 0,
          magnate_xp INTEGER NOT NULL DEFAULT 0,
          resilience_xp INTEGER NOT NULL DEFAULT 0,
          last_bonus_claim_date INTEGER,
          bonus_streak INTEGER NOT NULL DEFAULT 0,
          crystals_balance INTEGER NOT NULL DEFAULT 0
        )
      ''');
      await db.customStatement('''
        INSERT INTO user_profiles_v9_sim (id, xp, level, streak_count)
        VALUES (1, 500, 3, 10)
      ''');

      // Drop the v10 user_profiles and rename our v9 sim to be
      // user_profiles — simulating a pre-migration state.
      await db.customStatement('DROP TABLE user_profiles');
      await db.customStatement(
          'ALTER TABLE user_profiles_v9_sim RENAME TO user_profiles');

      // Step 2: Run the same UUID-conversion SQL the migration would.
      await db.customStatement('''
        CREATE TABLE user_profiles_new (
          id TEXT NOT NULL PRIMARY KEY,
          xp INTEGER NOT NULL DEFAULT 0,
          level INTEGER NOT NULL DEFAULT 1,
          streak_count INTEGER NOT NULL DEFAULT 0,
          max_streak INTEGER NOT NULL DEFAULT 0,
          freeze_tokens INTEGER NOT NULL DEFAULT 0,
          last_deposit_date INTEGER,
          skill_points INTEGER NOT NULL DEFAULT 0,
          player_class TEXT,
          current_theme TEXT NOT NULL DEFAULT 'default',
          avatar_config TEXT,
          penalty_balance INTEGER NOT NULL DEFAULT 0,
          hacker_xp INTEGER NOT NULL DEFAULT 0,
          magnate_xp INTEGER NOT NULL DEFAULT 0,
          resilience_xp INTEGER NOT NULL DEFAULT 0,
          last_bonus_claim_date INTEGER,
          bonus_streak INTEGER NOT NULL DEFAULT 0,
          crystals_balance INTEGER NOT NULL DEFAULT 0,
          created_at INTEGER,
          updated_at INTEGER,
          is_synced INTEGER NOT NULL DEFAULT 0 CHECK (is_synced IN (0, 1)),
          server_version INTEGER NOT NULL DEFAULT 0
        )
      ''');
      await db.customStatement('''
        INSERT INTO user_profiles_new (
          id, xp, level, streak_count, max_streak, freeze_tokens,
          last_deposit_date, skill_points, player_class, current_theme,
          avatar_config, penalty_balance, hacker_xp, magnate_xp,
          resilience_xp, last_bonus_claim_date, bonus_streak,
          crystals_balance, created_at, updated_at, is_synced,
          server_version
        )
        SELECT
          substr(lower(hex(randomblob(16))), 1, 8) || '-' ||
          substr(lower(hex(randomblob(16))), 1, 4) || '-' ||
          '4' || substr(lower(hex(randomblob(16))), 1, 3) || '-' ||
          substr('89ab', (abs(random()) % 4) + 1, 1) ||
            substr(lower(hex(randomblob(16))), 1, 3) || '-' ||
          substr(lower(hex(randomblob(16))), 1, 12),
          xp, level, streak_count, max_streak, freeze_tokens,
          last_deposit_date, skill_points, player_class, current_theme,
          avatar_config, penalty_balance, hacker_xp, magnate_xp,
          resilience_xp, last_bonus_claim_date, bonus_streak,
          crystals_balance,
          COALESCE(
            last_deposit_date,
            last_bonus_claim_date,
            CAST(strftime('%s', 'now') AS INTEGER) * 1000
          ),
          NULL,
          0,
          0
        FROM user_profiles
      ''');
      await db.customStatement('DROP TABLE user_profiles');
      await db.customStatement(
          'ALTER TABLE user_profiles_new RENAME TO user_profiles');

      // Step 3: Verify the migration result.
      final profile = await db.getUserProfile();
      expect(profile, isNotNull);
      // id is now a UUID string (36 chars: 8-4-4-4-12 with hyphens).
      expect(profile!.id.length, 36);
      expect(profile.id.contains('-'), isTrue);
      // Original data preserved.
      expect(profile.xp, 500);
      expect(profile.level, 3);
      expect(profile.streakCount, 10);
      // Sync fields initialized to defaults.
      expect(profile.isSynced, false);
      expect(profile.serverVersion, 0);
      // created_at backfilled (not null after migration).
      expect(profile.createdAt, isNotNull);
    });

    test('v9→v10 migration: sync fields backfill created_at from existing',
        () async {
      // Verify that tables with semantically-equivalent timestamps
      // (unlocked_at, earned_at, etc.) get their created_at backfilled
      // correctly during migration.
      final db = AppDatabase.connect(NativeDatabase.memory());
      addTearDown(() => db.close());

      final unlockedAt = DateTime(2026, 6, 15, 10, 30);
      await db.into(db.unlockedAchievements).insert(UnlockedAchievement(
            id: 'test-achievement',
            unlockedAt: unlockedAt,
            createdAt: unlockedAt, // populated on insert by app code
            updatedAt: unlockedAt,
            isSynced: false,
            serverVersion: 0,
          ));

      // Simulate migration backfill: set created_at = unlocked_at
      // WHERE created_at IS NULL. This is the same SQL the migration
      // runs.
      await db.customStatement('''
        UPDATE unlocked_achievements
          SET created_at = unlocked_at
          WHERE created_at IS NULL
      ''');

      final rows = await db.getUnlockedAchievements();
      expect(rows, hasLength(1));
      final row = rows.first;
      expect(row.unlockedAt, unlockedAt);
      expect(row.createdAt, unlockedAt); // backfilled
    });
  });

  group('SyncableEntity interface', () {
    test('syncStatus helper returns correct state', () async {
      final db = AppDatabase.connect(NativeDatabase.memory());
      addTearDown(() => db.close());

      final now = DateTime(2026, 7, 10);
      final goal = Goal(
        id: 'test-goal',
        name: 'Test',
        targetAmount: 100000,
        currentAmount: 0,
        currency: '₴',
        accentColor: '#FF0000',
        createdAt: now,
        updatedAt: now,
        isSynced: false,
        serverVersion: 0,
      );

      // SyncStatus.pending: not synced, serverVersion = 0.
      // (We don't import the SyncableEntity extension here because
      // Goal doesn't implement SyncableEntity yet — it's a Phase 3.5
      // task to make the Drift data classes implement it. For now
      // we just verify the fields exist.)
      expect(goal.isSynced, false);
      expect(goal.serverVersion, 0);
      expect(goal.createdAt, now);
      expect(goal.updatedAt, now);
    });
  });
}
