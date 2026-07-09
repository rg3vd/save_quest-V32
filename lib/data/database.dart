import 'package:drift/drift.dart';
import 'connection/connection.dart';

part 'database.g.dart';

typedef Lootbox = Lootboxe;

/// All monetary columns store values in MINOR UNITS (kopecks / cents).
/// 1 UAH = 100 kopecks. Use money_utils.dart for conversion.
class Goals extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  /// Target amount in minor units (kopecks).
  IntColumn get targetAmount => integer()();
  /// Current accumulated amount in minor units (kopecks).
  IntColumn get currentAmount => integer()();
  TextColumn get currency => text()();
  TextColumn get accentColor => text()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class Deposits extends Table {
  TextColumn get id => text()();
  /// Total deposit amount in minor units (kopecks).
  IntColumn get amount => integer()();
  /// Amount allocated to Goal A in minor units (kopecks).
  ///
  /// @deprecated Phase 2 — replaced by [DepositAllocations]. Kept
  /// nullable for the deprecation period so legacy code can still read
  /// historical rows where it was NOT NULL. New deposits via the new
  /// DepositService path still populate this column (dual-write) so
  /// legacy UI keeps working during the migration window. Will be
  /// dropped in Phase 2.6 once all UI has migrated to N-Goals.
  IntColumn get goalAAmount => integer().nullable()();
  /// Amount allocated to Goal B in minor units (kopecks).
  /// @deprecated See [goalAAmount].
  IntColumn get goalBAmount => integer().nullable()();
  TextColumn get note => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Phase 2 — N-Goals Architecture.
///
/// Each row represents one slice of a deposit allocated to a single goal.
/// A deposit with split 50/50 between goal_a and goal_b produces two rows.
/// A deposit fully allocated to one goal produces one row.
///
/// The sum of all [amount]s for a given [depositId] equals the
/// [Deposits.amount] of the parent deposit (enforced at the
/// application layer in `DepositService._validateAllocations`).
///
/// Legacy columns `Deposits.goalAAmount` / `goalBAmount` are kept
/// for the deprecation period and dual-populated by `DepositService`
/// so legacy UI code keeps working.
class DepositAllocations extends Table {
  /// UUID v4 primary key.
  TextColumn get id => text()();
  /// Foreign key to [Deposits.id].
  TextColumn get depositId => text()();
  /// Foreign key to [Goals.id].
  TextColumn get goalId => text()();
  /// Allocated amount in minor units (kopecks). Always > 0; zero-amount
  /// allocations are filtered out by the application layer.
  IntColumn get amount => integer()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class UserProfiles extends Table {
  IntColumn get id => integer().withDefault(const Constant(1))();
  IntColumn get xp => integer().withDefault(const Constant(0))();
  IntColumn get level => integer().withDefault(const Constant(1))();
  IntColumn get streakCount => integer().withDefault(const Constant(0))();
  IntColumn get maxStreak => integer().withDefault(const Constant(0))();
  IntColumn get freezeTokens => integer().withDefault(const Constant(0))();
  DateTimeColumn get lastDepositDate => dateTime().nullable()();
  IntColumn get skillPoints => integer().withDefault(const Constant(0))();
  TextColumn get playerClass => text().nullable()();
  TextColumn get currentTheme => text().withDefault(const Constant('default'))();
  TextColumn get avatarConfig => text().nullable()();
  IntColumn get penaltyBalance => integer().withDefault(const Constant(0))();
  IntColumn get hackerXp => integer().withDefault(const Constant(0))();
  IntColumn get magnateXp => integer().withDefault(const Constant(0))();
  IntColumn get resilienceXp => integer().withDefault(const Constant(0))();
  DateTimeColumn get lastBonusClaimDate => dateTime().nullable()();
  IntColumn get bonusStreak => integer().withDefault(const Constant(0))();
  IntColumn get crystalsBalance => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

class UnlockedAchievements extends Table {
  TextColumn get id => text()();
  DateTimeColumn get unlockedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class UnlockedSkills extends Table {
  TextColumn get id => text()();
  DateTimeColumn get unlockedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class Lootboxes extends Table {
  TextColumn get id => text()();
  TextColumn get rarity => text()();
  BoolColumn get isOpened => boolean().withDefault(const Constant(false))();
  DateTimeColumn get earnedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class Pets extends Table {
  TextColumn get id => text()();
  TextColumn get petType => text()();
  IntColumn get happinessLevel => integer().withDefault(const Constant(100))();
  DateTimeColumn get lastFedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class Squads extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  IntColumn get totalXp => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

class SideQuests extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get description => text()();
  BoolColumn get isCompleted => boolean().withDefault(const Constant(false))();
  DateTimeColumn get expiresAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class TransactionTags extends Table {
  TextColumn get id => text()();
  TextColumn get depositId => text()();
  TextColumn get tag => text()();

  @override
  Set<Column> get primaryKey => {id};
}

class VoiceLogs extends Table {
  TextColumn get id => text()();
  TextColumn get depositId => text()();
  TextColumn get filePath => text()();
  DateTimeColumn get recordedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class PenaltyHabits extends Table {
  TextColumn get id => text()();
  TextColumn get habitName => text()();
  IntColumn get penaltyAmount => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

class JointGoals extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  IntColumn get targetAmount => integer()(); // minor units
  IntColumn get currentAmount => integer().withDefault(const Constant(0))();
  DateTimeColumn get deadline => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class JointGoalMembers extends Table {
  TextColumn get id => text()();
  TextColumn get goalId => text()();
  TextColumn get memberName => text()();
  IntColumn get contributedAmount => integer().withDefault(const Constant(0))();
  IntColumn get avatarIndex => integer().withDefault(const Constant(0))();
  BoolColumn get isCurrentUser => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

class AvoidedPurchases extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  IntColumn get amount => integer()(); // minor units
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(tables: [
  Goals,
  Deposits,
  DepositAllocations,
  UserProfiles,
  UnlockedAchievements,
  UnlockedSkills,
  Lootboxes,
  Pets,
  Squads,
  SideQuests,
  TransactionTags,
  VoiceLogs,
  PenaltyHabits,
  JointGoals,
  JointGoalMembers,
  AvoidedPurchases
])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(openConnection());

  AppDatabase.connect(super.connection);

  @override
  int get schemaVersion => 9;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) => m.createAll(),
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            // Migrate goals: real → integer (kopecks)
            // SQLite does not support ALTER COLUMN, so we recreate the table.
            await customStatement('''
              CREATE TABLE goals_new (
                id TEXT NOT NULL PRIMARY KEY,
                name TEXT NOT NULL,
                target_amount INTEGER NOT NULL,
                current_amount INTEGER NOT NULL,
                currency TEXT NOT NULL,
                accent_color TEXT NOT NULL,
                created_at INTEGER NOT NULL
              )
            ''');
            await customStatement('''
              INSERT INTO goals_new
                SELECT id, name,
                  CAST(ROUND(target_amount * 100) AS INTEGER),
                  CAST(ROUND(current_amount * 100) AS INTEGER),
                  currency, accent_color,
                  created_at
                FROM goals
            ''');
            await customStatement('DROP TABLE goals');
            await customStatement('ALTER TABLE goals_new RENAME TO goals');

            // Migrate deposits: real → integer (kopecks)
            await customStatement('''
              CREATE TABLE deposits_new (
                id TEXT NOT NULL PRIMARY KEY,
                amount INTEGER NOT NULL,
                goal_a_amount INTEGER NOT NULL,
                goal_b_amount INTEGER NOT NULL,
                note TEXT,
                created_at INTEGER NOT NULL,
                is_deleted INTEGER NOT NULL DEFAULT 0
                  CHECK (is_deleted IN (0, 1))
              )
            ''');
            await customStatement('''
              INSERT INTO deposits_new
                SELECT id,
                  CAST(ROUND(amount * 100) AS INTEGER),
                  CAST(ROUND(goal_a_amount * 100) AS INTEGER),
                  CAST(ROUND(goal_b_amount * 100) AS INTEGER),
                  note, created_at, is_deleted
                FROM deposits
            ''');
            await customStatement('DROP TABLE deposits');
            await customStatement('ALTER TABLE deposits_new RENAME TO deposits');
          }
          if (from < 3) {
            await m.addColumn(userProfiles, userProfiles.skillPoints);
            await m.addColumn(userProfiles, userProfiles.playerClass);
            await m.addColumn(userProfiles, userProfiles.currentTheme);
            await m.addColumn(userProfiles, userProfiles.avatarConfig);
            await m.addColumn(userProfiles, userProfiles.penaltyBalance);

            await m.createTable(lootboxes);
            await m.createTable(pets);
            await m.createTable(squads);
            await m.createTable(sideQuests);
            await m.createTable(transactionTags);
            await m.createTable(voiceLogs);
            await m.createTable(penaltyHabits);
          }
          if (from < 4) {
            await m.createTable(unlockedSkills);
          }
          if (from < 5) {
            await m.addColumn(userProfiles, userProfiles.hackerXp);
            await m.addColumn(userProfiles, userProfiles.magnateXp);
            await m.addColumn(userProfiles, userProfiles.resilienceXp);
          }
          if (from < 6) {
            await m.addColumn(userProfiles, userProfiles.lastBonusClaimDate);
            await m.addColumn(userProfiles, userProfiles.bonusStreak);
            await m.addColumn(userProfiles, userProfiles.crystalsBalance);
          }
          if (from < 7) {
            await m.createTable(jointGoals);
            await m.createTable(jointGoalMembers);
          }
          if (from < 8) {
            await m.createTable(avoidedPurchases);
          }
          if (from < 9) {
            // ===========================================================
            // Phase 2 — N-Goals Architecture migration.
            //
            // 1. Create the new `deposit_allocations` table.
            // 2. For each existing deposit, backfill one allocation row
            //    per non-zero legacy column (goal_a, goal_b).
            // 3. Rebuild the `deposits` table to make `goal_a_amount`
            //    and `goal_b_amount` NULLABLE (deprecation period).
            //    Old rows keep their values; new rows from the new
            //    DepositService path will dual-write for backward
            //    compatibility with legacy UI code.
            // ===========================================================

            // (1) Create the allocations table.
            await m.createTable(depositAllocations);

            // (2) Backfill allocations from legacy goalAAmount/goalBAmount.
            //    We use raw SQL because Drift's DSL can't express
            //    `INSERT ... SELECT` cleanly here.
            await customStatement('''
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
            await customStatement('''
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

            // (3) Rebuild deposits table with nullable legacy columns.
            await customStatement('''
              CREATE TABLE deposits_new (
                id TEXT NOT NULL PRIMARY KEY,
                amount INTEGER NOT NULL,
                goal_a_amount INTEGER,
                goal_b_amount INTEGER,
                note TEXT,
                created_at INTEGER NOT NULL,
                is_deleted INTEGER NOT NULL DEFAULT 0
                  CHECK (is_deleted IN (0, 1))
              )
            ''');
            await customStatement('''
              INSERT INTO deposits_new
                (id, amount, goal_a_amount, goal_b_amount, note, created_at, is_deleted)
              SELECT
                id, amount, goal_a_amount, goal_b_amount, note, created_at, is_deleted
              FROM deposits
            ''');
            await customStatement('DROP TABLE deposits');
            await customStatement('ALTER TABLE deposits_new RENAME TO deposits');
          }
        },
      );

  // ==========================================
  // GOAL QUERIES
  // ==========================================
  Stream<List<Goal>> watchAllGoals() => select(goals).watch();
  Future<List<Goal>> getAllGoals() => select(goals).get();
  Future<Goal?> getGoalById(String id) => (select(goals)..where((tbl) => tbl.id.equals(id))).getSingleOrNull();
  Future<int> insertGoal(Goal goal) => into(goals).insert(goal, mode: InsertMode.insertOrReplace);
  Future<bool> updateGoal(Goal goal) => update(goals).replace(goal);

  // ==========================================
  // DEPOSIT QUERIES
  // ==========================================
  Stream<List<Deposit>> watchAllDeposits() => 
      (select(deposits)..where((tbl) => tbl.isDeleted.equals(false))..orderBy([(t) => OrderingTerm.desc(t.createdAt)])).watch();
  
  Future<List<Deposit>> getAllDeposits() => 
      (select(deposits)..where((tbl) => tbl.isDeleted.equals(false))..orderBy([(t) => OrderingTerm.desc(t.createdAt)])).get();

  Future<int> insertDeposit(Deposit deposit) => into(deposits).insert(deposit);

  // Update a deposit and adjust Goal amounts (within transactions)
  Future<void> saveDepositAndUpdateGoals({
    required Deposit deposit,
    required int goalADelta,
    required int goalBDelta,
  }) async {
    await transaction(() async {
      // Insert the deposit
      await insertDeposit(deposit);

      // Adjust Goal A
      final goalA = await getGoalById('goal_a');
      if (goalA != null) {
        await updateGoal(goalA.copyWith(
          currentAmount: goalA.currentAmount + goalADelta,
        ));
      }

      // Adjust Goal B
      final goalB = await getGoalById('goal_b');
      if (goalB != null) {
        await updateGoal(goalB.copyWith(
          currentAmount: goalB.currentAmount + goalBDelta,
        ));
      }
    });
  }

  // Delete a deposit (soft delete) and revert Goal amounts
  Future<void> softDeleteDepositAndUpdateGoals({
    required String depositId,
    required int goalAAmount,
    required int goalBAmount,
  }) async {
    await transaction(() async {
      // Mark deposit as deleted
      await (update(deposits)..where((tbl) => tbl.id.equals(depositId))).write(
        const DepositsCompanion(isDeleted: Value(true)),
      );

      // Revert Goal A
      final goalA = await getGoalById('goal_a');
      if (goalA != null) {
        await updateGoal(goalA.copyWith(
          currentAmount: (goalA.currentAmount - goalAAmount).clamp(0, 999999999),
        ));
      }

      // Revert Goal B
      final goalB = await getGoalById('goal_b');
      if (goalB != null) {
        await updateGoal(goalB.copyWith(
          currentAmount: (goalB.currentAmount - goalBAmount).clamp(0, 999999999),
        ));
      }
    });
  }

  // ==========================================
  // DEPOSIT ALLOCATION QUERIES (Phase 2 — N-Goals)
  // ==========================================

  /// Insert a batch of allocation rows for a single deposit. Caller is
  /// responsible for ensuring the deposit row already exists and the
  /// sum of [allocations] equals the deposit's amount.
  Future<void> insertAllocations(List<DepositAllocation> allocations) async {
    await batch((b) => b.insertAll(depositAllocations, allocations));
  }

  /// All allocations for a single deposit, ordered by goal_id for
  /// deterministic iteration.
  Future<List<DepositAllocation>> getAllocationsForDeposit(String depositId) =>
      (select(depositAllocations)
            ..where((t) => t.depositId.equals(depositId))
            ..orderBy([(t) => OrderingTerm.asc(t.goalId)]))
          .get();

  /// Stream of all allocations across all non-deleted deposits. Used by
  /// the analytics screen to aggregate per-goal totals.
  Stream<List<DepositAllocation>> watchAllAllocations() =>
      (select(depositAllocations)
            ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
          .watch();

  /// All allocations to a single goal across all deposits — used by the
  /// history screen's per-goal filter.
  Future<List<DepositAllocation>> getAllocationsForGoal(String goalId) =>
      (select(depositAllocations)
            ..where((t) => t.goalId.equals(goalId)))
          .get();

  /// Soft-delete a deposit and revert ALL its allocations from the
  /// corresponding goals. Reads allocations from `deposit_allocations`
  /// so the caller does not need to pass amounts explicitly (unlike
  /// the legacy [softDeleteDepositAndUpdateGoals] which requires
  /// `goalAAmount`/`goalBAmount`).
  ///
  /// Also nulls out the legacy `goal_a_amount` / `goal_b_amount` columns
  /// for the soft-deleted deposit to avoid double-counting if the row
  /// is later inspected by legacy code.
  Future<void> softDeleteDepositAndRevertAllocations(
      String depositId) async {
    await transaction(() async {
      // 1. Read all allocations for this deposit.
      final allocations = await getAllocationsForDeposit(depositId);

      // 2. Revert each goal's currentAmount by the allocated value.
      //    Group by goalId in case (defensively) there are multiple
      //    rows for the same goal.
      final byGoal = <String, int>{};
      for (final a in allocations) {
        byGoal[a.goalId] = (byGoal[a.goalId] ?? 0) + a.amount;
      }
      for (final entry in byGoal.entries) {
        final goal = await getGoalById(entry.key);
        if (goal != null) {
          await updateGoal(goal.copyWith(
            currentAmount:
                (goal.currentAmount - entry.value).clamp(0, 999999999),
          ));
        }
      }

      // 3. Mark deposit as soft-deleted.
      await (update(deposits)..where((tbl) => tbl.id.equals(depositId)))
          .write(const DepositsCompanion(isDeleted: Value(true)));
    });
  }

  /// Save a deposit with N allocations, dual-writing legacy
  /// `goal_a_amount` / `goal_b_amount` for backward compatibility with
  /// UI code that still reads those columns.
  ///
  /// Preconditions (validated by [DepositService]):
  ///   - sum(allocations.amount) == deposit.amount
  ///   - all allocation.goalId refer to existing goals
  Future<void> saveDepositWithAllocations({
    required Deposit deposit,
    required List<DepositAllocation> allocations,
  }) async {
    await transaction(() async {
      // 1. Insert the deposit row with dual-write legacy columns.
      final goalASum = allocations
          .where((a) => a.goalId == 'goal_a')
          .fold<int>(0, (s, a) => s + a.amount);
      final goalBSum = allocations
          .where((a) => a.goalId == 'goal_b')
          .fold<int>(0, (s, a) => s + a.amount);

      await into(deposits).insert(deposit.copyWith(
        goalAAmount: Value(goalASum),
        goalBAmount: Value(goalBSum),
      ));

      // 2. Insert all allocation rows.
      await insertAllocations(allocations);

      // 3. Update each goal's currentAmount.
      final byGoal = <String, int>{};
      for (final a in allocations) {
        byGoal[a.goalId] = (byGoal[a.goalId] ?? 0) + a.amount;
      }
      for (final entry in byGoal.entries) {
        final goal = await getGoalById(entry.key);
        if (goal != null) {
          await updateGoal(goal.copyWith(
            currentAmount: goal.currentAmount + entry.value,
          ));
        }
      }
    });
  }

  // ==========================================
  // USER PROFILE & STREAK QUERIES
  // ==========================================
  Future<UserProfile?> getUserProfile() => (select(userProfiles)..where((tbl) => tbl.id.equals(1))).getSingleOrNull();
  Stream<UserProfile?> watchUserProfile() => (select(userProfiles)..where((tbl) => tbl.id.equals(1))).watchSingleOrNull();
  Future<int> insertUserProfile(UserProfile profile) => into(userProfiles).insert(profile, mode: InsertMode.insertOrReplace);
  Future<bool> updateUserProfile(UserProfile profile) => update(userProfiles).replace(profile);

  // ==========================================
  // ACHIEVEMENTS QUERIES
  // ==========================================
  Future<List<UnlockedAchievement>> getUnlockedAchievements() => select(unlockedAchievements).get();
  Stream<List<UnlockedAchievement>> watchUnlockedAchievements() => select(unlockedAchievements).watch();
  Future<int> unlockAchievement(String id) => into(unlockedAchievements).insert(
    UnlockedAchievement(id: id, unlockedAt: DateTime.now()),
    mode: InsertMode.insertOrReplace,
  );

  // ==========================================
  // SKILL TREE QUERIES
  // ==========================================
  Future<List<UnlockedSkill>> getUnlockedSkills() => select(unlockedSkills).get();
  Stream<List<UnlockedSkill>> watchUnlockedSkills() => select(unlockedSkills).watch();
  Future<bool> isSkillUnlocked(String id) async {
    final result = await (select(unlockedSkills)..where((t) => t.id.equals(id))).getSingleOrNull();
    return result != null;
  }
  Future<int> unlockSkill(String id) => into(unlockedSkills).insert(
    UnlockedSkill(id: id, unlockedAt: DateTime.now()),
    mode: InsertMode.insertOrReplace,
  );
}

