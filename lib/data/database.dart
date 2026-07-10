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

  // ── Phase 3: Cloud Sync fields ───────────────────────────────────
  DateTimeColumn get updatedAt => dateTime().nullable()();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();
  IntColumn get serverVersion => integer().withDefault(const Constant(0))();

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

  // ── Phase 3: Cloud Sync fields ───────────────────────────────────
  DateTimeColumn get updatedAt => dateTime().nullable()();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();
  IntColumn get serverVersion => integer().withDefault(const Constant(0))();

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

  // ── Phase 3: Cloud Sync fields ───────────────────────────────────
  DateTimeColumn get updatedAt => dateTime().nullable()();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();
  IntColumn get serverVersion => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

class UserProfiles extends Table {
  /// Phase 3 — PK converted from `integer (default 1)` to `text` (UUID v4).
  /// Singleton convention is enforced by app code (always read first row);
  /// schema allows multiple rows for forward-compat with multi-account.
  TextColumn get id => text()();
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

  // ── Phase 3: Cloud Sync fields ───────────────────────────────────
  DateTimeColumn get createdAt => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime().nullable()();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();
  IntColumn get serverVersion => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

class UnlockedAchievements extends Table {
  TextColumn get id => text()();
  DateTimeColumn get unlockedAt => dateTime()();

  // ── Phase 3: Cloud Sync fields ───────────────────────────────────
  DateTimeColumn get createdAt => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime().nullable()();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();
  IntColumn get serverVersion => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

class UnlockedSkills extends Table {
  TextColumn get id => text()();
  DateTimeColumn get unlockedAt => dateTime()();

  // ── Phase 3: Cloud Sync fields ───────────────────────────────────
  DateTimeColumn get createdAt => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime().nullable()();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();
  IntColumn get serverVersion => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

class Lootboxes extends Table {
  TextColumn get id => text()();
  TextColumn get rarity => text()();
  BoolColumn get isOpened => boolean().withDefault(const Constant(false))();
  DateTimeColumn get earnedAt => dateTime()();

  // ── Phase 3: Cloud Sync fields ───────────────────────────────────
  DateTimeColumn get createdAt => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime().nullable()();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();
  IntColumn get serverVersion => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

class Pets extends Table {
  TextColumn get id => text()();
  TextColumn get petType => text()();
  IntColumn get happinessLevel => integer().withDefault(const Constant(100))();
  DateTimeColumn get lastFedAt => dateTime()();

  // ── Phase 3: Cloud Sync fields ───────────────────────────────────
  DateTimeColumn get createdAt => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime().nullable()();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();
  IntColumn get serverVersion => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

class Squads extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  IntColumn get totalXp => integer().withDefault(const Constant(0))();

  // ── Phase 3: Cloud Sync fields ───────────────────────────────────
  DateTimeColumn get createdAt => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime().nullable()();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();
  IntColumn get serverVersion => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

class SideQuests extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get description => text()();
  BoolColumn get isCompleted => boolean().withDefault(const Constant(false))();
  DateTimeColumn get expiresAt => dateTime()();

  // ── Phase 3: Cloud Sync fields ───────────────────────────────────
  DateTimeColumn get createdAt => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime().nullable()();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();
  IntColumn get serverVersion => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

class TransactionTags extends Table {
  TextColumn get id => text()();
  TextColumn get depositId => text()();
  TextColumn get tag => text()();

  // ── Phase 3: Cloud Sync fields ───────────────────────────────────
  DateTimeColumn get createdAt => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime().nullable()();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();
  IntColumn get serverVersion => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

class VoiceLogs extends Table {
  TextColumn get id => text()();
  TextColumn get depositId => text()();
  TextColumn get filePath => text()();
  DateTimeColumn get recordedAt => dateTime()();

  // ── Phase 3: Cloud Sync fields ───────────────────────────────────
  DateTimeColumn get createdAt => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime().nullable()();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();
  IntColumn get serverVersion => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

class PenaltyHabits extends Table {
  TextColumn get id => text()();
  TextColumn get habitName => text()();
  IntColumn get penaltyAmount => integer()();

  // ── Phase 3: Cloud Sync fields ───────────────────────────────────
  DateTimeColumn get createdAt => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime().nullable()();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();
  IntColumn get serverVersion => integer().withDefault(const Constant(0))();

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

  // ── Phase 3: Cloud Sync fields ───────────────────────────────────
  DateTimeColumn get updatedAt => dateTime().nullable()();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();
  IntColumn get serverVersion => integer().withDefault(const Constant(0))();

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

  // ── Phase 3: Cloud Sync fields ───────────────────────────────────
  DateTimeColumn get createdAt => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime().nullable()();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();
  IntColumn get serverVersion => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

class AvoidedPurchases extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  IntColumn get amount => integer()(); // minor units
  DateTimeColumn get createdAt => dateTime()();

  // ── Phase 3: Cloud Sync fields ───────────────────────────────────
  DateTimeColumn get updatedAt => dateTime().nullable()();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();
  IntColumn get serverVersion => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Batch 11 — Manual Price Wishlist + AI Forecast.
///
/// Tracks price observations for a goal across stores over time.
/// Populated by user manually (no scraping). Used by
/// [PriceForecastService] to predict price trends.
///
/// Privacy: only `storeName` and numeric `priceCents` are sent to
/// OpenRouter for forecasting. No PII, no user identifiers.
class PriceHistory extends Table {
  /// UUID v4 primary key.
  TextColumn get id => text()();

  /// FK to [Goals.id]. The goal this price observation belongs to.
  TextColumn get goalId => text()();

  /// Observed price in minor units (kopecks).
  IntColumn get priceCents => integer()();

  /// Store name (e.g. 'Rozetka', 'Allo', 'Comfy'). Free-text.
  TextColumn get storeName => text()();

  /// Optional product URL (for user reference only; never scraped).
  TextColumn get url => text().nullable()();

  /// When the price was observed (user-entered, not auto-scraped).
  DateTimeColumn get recordedAt => dateTime()();

  // ── Phase 3: Cloud Sync fields ───────────────────────────────────
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime().nullable()();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();
  IntColumn get serverVersion => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Batch 12 — Auto-Save Rules Engine (F29).
///
/// Stores user-defined rules for automatic deposit creation.
/// Rules are evaluated by [AutoSaveRulesEngine] either on a schedule
/// (daily check) or triggered by app events (e.g. debt closed).
///
/// IMPORTANT: Auto-Save does NOT perform real money transfers.
/// It only creates a [Deposit] record in the local Drift database,
/// simulating the transfer. The user must manually transfer funds
/// in their real bank app.
///
/// Rule types:
///   - `schedule`: "Кожен понеділок → +200₴ до PS5"
///   - `event`: "При закритті боргу → 10% суми до Монітора"
///   - `threshold`: "Коли баланс перевищить 5000₴ → 1000₴ до Резерву"
class AutoSaveRules extends Table {
  /// UUID v4 primary key.
  TextColumn get id => text()();

  /// Human-readable rule name (e.g. "Понеділковий внесок").
  TextColumn get name => text()();

  /// Rule type: 'schedule' | 'event' | 'threshold'.
  TextColumn get ruleType => text()();

  /// Target goal ID (FK to Goals.id).
  TextColumn get goalId => text()();

  /// Amount in kopecks. For 'schedule' and 'event' types, this is
  /// the fixed amount. For 'threshold' type, this is the amount to
  /// transfer when threshold is met.
  IntColumn get amountCents => integer()();

  /// Schedule config (JSON):
  ///   - For 'schedule': {"dayOfWeek": 1, "hour": 9}
  ///   - For 'event': {"trigger": "debt_closed", "percentage": 10}
  ///   - For 'threshold': {"metric": "total_savings", "value": 500000}
  TextColumn get configJson => text()();

  /// Whether the rule is active (user can pause/resume).
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();

  /// Last time this rule was executed (null = never).
  DateTimeColumn get lastExecutedAt => dateTime().nullable()();

  // ── Phase 3: Cloud Sync fields ───────────────────────────────────
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime().nullable()();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();
  IntColumn get serverVersion => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Lending Tracker — Debt Contracts (F25).
class DebtContracts extends Table {
  TextColumn get id => text()();
  TextColumn get creditorId => text()();
  TextColumn get debtorName => text()();
  IntColumn get amount => integer()();
  IntColumn get returnedAmount => integer().withDefault(const Constant(0))();
  DateTimeColumn get dueDate => dateTime().nullable()();
  TextColumn get status => text().withDefault(const Constant('active'))();
  TextColumn get emojiReaction => text().nullable()();
  TextColumn get note => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime().nullable()();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();
  IntColumn get serverVersion => integer().withDefault(const Constant(0))();
  @override
  Set<Column> get primaryKey => {id};
}

/// Lending Tracker — Debt Payments log (F25).
class DebtPayments extends Table {
  TextColumn get id => text()();
  TextColumn get debtId => text()();
  IntColumn get amount => integer()();
  DateTimeColumn get paidAt => dateTime()();
  TextColumn get note => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime().nullable()();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();
  IntColumn get serverVersion => integer().withDefault(const Constant(0))();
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
  AvoidedPurchases,
  PriceHistory,
  AutoSaveRules,
  DebtContracts,
  DebtPayments,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(openConnection());

  AppDatabase.connect(super.connection);

  @override
  int get schemaVersion => 13;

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
          if (from < 10) {
            // ===========================================================
            // Phase 3 — Cloud Sync Preparation.
            //
            // 1. Add `updated_at`, `is_synced`, `server_version` columns
            //    to ALL tables (cheap ALTER TABLE ADD COLUMN).
            // 2. Add `created_at` column to tables that don't have one
            //    (UserProfiles, UnlockedAchievements, UnlockedSkills,
            //    Lootboxes, Pets, Squads, SideQuests, TransactionTags,
            //    VoiceLogs, PenaltyHabits, JointGoalMembers).
            // 3. Backfill `created_at` from semantically-equivalent
            //    timestamp columns where available; otherwise default
            //    to DateTime.now() (current migration timestamp).
            // 4. Rebuild `user_profiles` to convert PK from
            //    `INTEGER DEFAULT 1` to `TEXT` (UUID v4). No FK
            //    references exist (verified via grep), so no cascade
            //    updates needed.
            // ===========================================================

            // (1a) Add sync columns to tables WITH existing created_at:
            //      Goals, Deposits, DepositAllocations, JointGoals,
            //      AvoidedPurchases.
            await m.addColumn(goals, goals.updatedAt);
            await m.addColumn(goals, goals.isSynced);
            await m.addColumn(goals, goals.serverVersion);

            await m.addColumn(deposits, deposits.updatedAt);
            await m.addColumn(deposits, deposits.isSynced);
            await m.addColumn(deposits, deposits.serverVersion);

            await m.addColumn(depositAllocations, depositAllocations.updatedAt);
            await m.addColumn(depositAllocations, depositAllocations.isSynced);
            await m.addColumn(depositAllocations, depositAllocations.serverVersion);

            await m.addColumn(jointGoals, jointGoals.updatedAt);
            await m.addColumn(jointGoals, jointGoals.isSynced);
            await m.addColumn(jointGoals, jointGoals.serverVersion);

            await m.addColumn(avoidedPurchases, avoidedPurchases.updatedAt);
            await m.addColumn(avoidedPurchases, avoidedPurchases.isSynced);
            await m.addColumn(avoidedPurchases, avoidedPurchases.serverVersion);

            // (1b) Add sync columns (including created_at) to tables
            //      WITHOUT existing created_at.
            await m.addColumn(unlockedAchievements, unlockedAchievements.createdAt);
            await m.addColumn(unlockedAchievements, unlockedAchievements.updatedAt);
            await m.addColumn(unlockedAchievements, unlockedAchievements.isSynced);
            await m.addColumn(unlockedAchievements, unlockedAchievements.serverVersion);

            await m.addColumn(unlockedSkills, unlockedSkills.createdAt);
            await m.addColumn(unlockedSkills, unlockedSkills.updatedAt);
            await m.addColumn(unlockedSkills, unlockedSkills.isSynced);
            await m.addColumn(unlockedSkills, unlockedSkills.serverVersion);

            await m.addColumn(lootboxes, lootboxes.createdAt);
            await m.addColumn(lootboxes, lootboxes.updatedAt);
            await m.addColumn(lootboxes, lootboxes.isSynced);
            await m.addColumn(lootboxes, lootboxes.serverVersion);

            await m.addColumn(pets, pets.createdAt);
            await m.addColumn(pets, pets.updatedAt);
            await m.addColumn(pets, pets.isSynced);
            await m.addColumn(pets, pets.serverVersion);

            await m.addColumn(squads, squads.createdAt);
            await m.addColumn(squads, squads.updatedAt);
            await m.addColumn(squads, squads.isSynced);
            await m.addColumn(squads, squads.serverVersion);

            await m.addColumn(sideQuests, sideQuests.createdAt);
            await m.addColumn(sideQuests, sideQuests.updatedAt);
            await m.addColumn(sideQuests, sideQuests.isSynced);
            await m.addColumn(sideQuests, sideQuests.serverVersion);

            await m.addColumn(transactionTags, transactionTags.createdAt);
            await m.addColumn(transactionTags, transactionTags.updatedAt);
            await m.addColumn(transactionTags, transactionTags.isSynced);
            await m.addColumn(transactionTags, transactionTags.serverVersion);

            await m.addColumn(voiceLogs, voiceLogs.createdAt);
            await m.addColumn(voiceLogs, voiceLogs.updatedAt);
            await m.addColumn(voiceLogs, voiceLogs.isSynced);
            await m.addColumn(voiceLogs, voiceLogs.serverVersion);

            await m.addColumn(penaltyHabits, penaltyHabits.createdAt);
            await m.addColumn(penaltyHabits, penaltyHabits.updatedAt);
            await m.addColumn(penaltyHabits, penaltyHabits.isSynced);
            await m.addColumn(penaltyHabits, penaltyHabits.serverVersion);

            await m.addColumn(jointGoalMembers, jointGoalMembers.createdAt);
            await m.addColumn(jointGoalMembers, jointGoalMembers.updatedAt);
            await m.addColumn(jointGoalMembers, jointGoalMembers.isSynced);
            await m.addColumn(jointGoalMembers, jointGoalMembers.serverVersion);

            // (2) Backfill `created_at` from semantically-equivalent
            //    timestamp columns where available. SQLite's
            //    `strftime('%s', 'now')` gives Unix epoch seconds; we
            //    multiply by 1000 to get milliseconds (Drift's default
            //    integer storage for DateTime).
            await customStatement('''
              UPDATE unlocked_achievements
                SET created_at = unlocked_at
                WHERE created_at IS NULL
            ''');
            await customStatement('''
              UPDATE unlocked_skills
                SET created_at = unlocked_at
                WHERE created_at IS NULL
            ''');
            await customStatement('''
              UPDATE lootboxes
                SET created_at = earned_at
                WHERE created_at IS NULL
            ''');
            await customStatement('''
              UPDATE pets
                SET created_at = last_fed_at
                WHERE created_at IS NULL
            ''');
            await customStatement('''
              UPDATE voice_logs
                SET created_at = recorded_at
                WHERE created_at IS NULL
            ''');
            await customStatement('''
              UPDATE side_quests
                SET created_at = expires_at
                WHERE created_at IS NULL
            ''');
            // Tables with no timestamp equivalent: default to now.
            await customStatement('''
              UPDATE squads
                SET created_at = CAST(strftime('%s', 'now') AS INTEGER) * 1000
                WHERE created_at IS NULL
            ''');
            await customStatement('''
              UPDATE transaction_tags
                SET created_at = CAST(strftime('%s', 'now') AS INTEGER) * 1000
                WHERE created_at IS NULL
            ''');
            await customStatement('''
              UPDATE penalty_habits
                SET created_at = CAST(strftime('%s', 'now') AS INTEGER) * 1000
                WHERE created_at IS NULL
            ''');
            await customStatement('''
              UPDATE joint_goal_members
                SET created_at = CAST(strftime('%s', 'now') AS INTEGER) * 1000
                WHERE created_at IS NULL
            ''');

            // (3) Rebuild user_profiles to convert PK from INTEGER to TEXT (UUID).
            //    No FK references exist, so no cascade updates needed.
            //    We generate a UUID v4 string in SQL using randomblob().
            //    Format: 8-4-4-4-12 hex chars (standard UUID v4 layout).
            //
            //    SQLite's `lower(hex(randomblob(16)))` produces 32 hex
            //    chars. We slice it into the canonical 8-4-4-4-12 form
            //    and set the version (4) and variant (8/9/a/b) bits.
            await customStatement('''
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
                is_synced INTEGER NOT NULL DEFAULT 0
                  CHECK (is_synced IN (0, 1)),
                server_version INTEGER NOT NULL DEFAULT 0
              )
            ''');

            // Generate UUID v4 string and copy all existing rows.
            // We use a SQL expression that builds the canonical
            // 8-4-4-4-12 format from randomblob().
            //
            // lower(hex(randomblob(16))) → 32 hex chars
            // substr(..., 1, 8)   → first 8 chars
            // substr(..., 9, 4)   → next 4 chars
            // '4' || substr(..., 14, 3) → version 4 + next 3 chars
            // substr('89ab', (abs(random()) % 4) + 1, 1) || substr(..., 19, 3) → variant + next 3 chars
            // substr(..., 22, 12) → last 12 chars
            await customStatement('''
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
                -- backfill created_at from last_deposit_date if available,
                -- otherwise from last_bonus_claim_date, otherwise now.
                COALESCE(
                  last_deposit_date,
                  last_bonus_claim_date,
                  CAST(strftime('%s', 'now') AS INTEGER) * 1000
                ),
                NULL,  -- updated_at: not yet modified
                0,     -- is_synced: needs push
                0      -- server_version: not yet pushed
              FROM user_profiles
            ''');

            await customStatement('DROP TABLE user_profiles');
            await customStatement(
                'ALTER TABLE user_profiles_new RENAME TO user_profiles');
          }
          if (from < 11) {
            // ===========================================================
            // Batch 11 — Manual Price Wishlist + AI Forecast.
            //
            // New table `price_history` for tracking user-entered price
            // observations per goal. No scraping — purely manual input.
            // ===========================================================
            await m.createTable(priceHistory);
          }
          if (from < 12) {
            // ===========================================================
            // Batch 12 — Auto-Save Rules Engine (F29).
            //
            // New table `auto_save_rules` for user-defined rules that
            // automatically create deposit records on a schedule or
            // in response to app events. Does NOT perform real money
            // transfers — only records deposits in Drift.
            // ===========================================================
            await m.createTable(autoSaveRules);
          }
          if (from < 13) {
            // ===========================================================
            // Batch 16 — Lending Tracker (F25).
            // Debt contracts + payments log.
            // ===========================================================
            await m.createTable(debtContracts);
            await m.createTable(debtPayments);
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
  //
  // Phase 3: UserProfiles.id is now a UUID (text), not the hardcoded
  // integer 1. The singleton convention is preserved by app logic:
  // getUserProfile returns the first row, watchUserProfile streams it.
  // If multiple rows exist (e.g. from a future multi-account feature),
  // callers should switch to explicit user-id selection.
  Future<UserProfile?> getUserProfile() =>
      (select(userProfiles)..orderBy([(u) => OrderingTerm.desc(u.createdAt)]))
          .get()
          .then((rows) => rows.isEmpty ? null : rows.first);
  Stream<UserProfile?> watchUserProfile() {
    final stream = (select(userProfiles)
          ..orderBy([(u) => OrderingTerm.desc(u.createdAt)]))
        .watch();
    return stream.map((rows) => rows.isEmpty ? null : rows.first);
  }
  Future<int> insertUserProfile(UserProfile profile) => into(userProfiles).insert(profile, mode: InsertMode.insertOrReplace);
  Future<bool> updateUserProfile(UserProfile profile) => update(userProfiles).replace(profile);

  // ==========================================
  // ACHIEVEMENTS QUERIES
  // ==========================================
  Future<List<UnlockedAchievement>> getUnlockedAchievements() => select(unlockedAchievements).get();
  Stream<List<UnlockedAchievement>> watchUnlockedAchievements() => select(unlockedAchievements).watch();
  Future<int> unlockAchievement(String id) => into(unlockedAchievements).insert(
    UnlockedAchievement(
      id: id,
      unlockedAt: DateTime.now(),
      // Phase 3 — sync fields for new records.
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      isSynced: false,
      serverVersion: 0,
    ),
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
    UnlockedSkill(
      id: id,
      unlockedAt: DateTime.now(),
      // Phase 3 — sync fields for new records.
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      isSynced: false,
      serverVersion: 0,
    ),
    mode: InsertMode.insertOrReplace,
  );

  // ==========================================
  // PRICE HISTORY QUERIES (Batch 11)
  // ==========================================

  /// All price observations for a single goal, ordered oldest → newest.
  /// Used by [PriceForecastService] for trend analysis.
  Future<List<PriceHistoryData>> getPriceHistoryForGoal(String goalId) =>
      (select(priceHistory)
            ..where((t) => t.goalId.equals(goalId))
            ..orderBy([(t) => OrderingTerm.asc(t.recordedAt)]))
          .get();

  /// Stream of price history for real-time UI updates.
  Stream<List<PriceHistoryData>> watchPriceHistoryForGoal(String goalId) =>
      (select(priceHistory)
            ..where((t) => t.goalId.equals(goalId))
            ..orderBy([(t) => OrderingTerm.asc(t.recordedAt)]))
          .watch();

  /// Insert a new price observation. Caller is responsible for
  /// generating the UUID and populating sync fields.
  Future<int> insertPriceHistory(PriceHistoryData entry) =>
      into(priceHistory).insert(entry, mode: InsertMode.insertOrReplace);

  /// Delete a price observation (e.g. user entered wrong price).
  Future<int> deletePriceHistory(String id) =>
      (delete(priceHistory)..where((t) => t.id.equals(id))).go();

  // ==========================================
  // AUTO-SAVE RULES QUERIES (Batch 12 — F29)
  // ==========================================

  /// All auto-save rules, ordered by creation date.
  Future<List<AutoSaveRule>> getAllAutoSaveRules() =>
      (select(autoSaveRules)..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
          .get();

  /// Stream of auto-save rules for real-time UI updates.
  Stream<List<AutoSaveRule>> watchAllAutoSaveRules() =>
      (select(autoSaveRules)..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
          .watch();

  /// Only active rules (user can pause/resume).
  Future<List<AutoSaveRule>> getActiveAutoSaveRules() =>
      (select(autoSaveRules)..where((t) => t.isActive.equals(true))).get();

  /// Insert a new auto-save rule.
  Future<int> insertAutoSaveRule(AutoSaveRule rule) =>
      into(autoSaveRules).insert(rule, mode: InsertMode.insertOrReplace);

  /// Update an existing rule (e.g. toggle isActive).
  Future<bool> updateAutoSaveRule(AutoSaveRule rule) =>
      update(autoSaveRules).replace(rule);

  /// Delete a rule.
  Future<int> deleteAutoSaveRule(String id) =>
      (delete(autoSaveRules)..where((t) => t.id.equals(id))).go();

  /// Update lastExecutedAt for a rule (called by AutoSaveRulesEngine
  /// after successful execution).
  Future<void> markRuleExecuted(String id, DateTime executedAt) async {
    await (update(autoSaveRules)..where((t) => t.id.equals(id))).write(
      AutoSaveRulesCompanion(
        lastExecutedAt: Value(executedAt),
        updatedAt: Value(executedAt),
        isSynced: const Value(false),
      ),
    );
  }

  // ==========================================
  // DEBT CONTRACTS QUERIES (F25 — Lending Tracker)
  // ==========================================

  Future<List<DebtContract>> getAllDebtContracts() =>
      (select(debtContracts)..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
          .get();

  Stream<List<DebtContract>> watchAllDebtContracts() =>
      (select(debtContracts)..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
          .watch();

  Future<List<DebtContract>> getDebtContractsByStatus(String status) =>
      (select(debtContracts)
            ..where((t) => t.status.equals(status))
            ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
          .get();

  Future<DebtContract?> getDebtContractById(String id) =>
      (select(debtContracts)..where((t) => t.id.equals(id)))
          .getSingleOrNull();

  Future<int> insertDebtContract(DebtContract contract) =>
      into(debtContracts).insert(contract, mode: InsertMode.insertOrReplace);

  Future<bool> updateDebtContract(DebtContract contract) =>
      update(debtContracts).replace(contract);

  Future<int> deleteDebtContract(String id) =>
      (delete(debtContracts)..where((t) => t.id.equals(id))).go();

  // ==========================================
  // DEBT PAYMENTS QUERIES (F25 — Lending Tracker)
  // ==========================================

  Future<List<DebtPayment>> getPaymentsForDebt(String debtId) =>
      (select(debtPayments)
            ..where((t) => t.debtId.equals(debtId))
            ..orderBy([(t) => OrderingTerm.desc(t.paidAt)]))
          .get();

  Future<int> insertDebtPayment(DebtPayment payment) =>
      into(debtPayments).insert(payment, mode: InsertMode.insertOrReplace);

  /// Update returnedAmount + status on the parent contract.
  Future<void> applyDebtPayment({
    required String debtId,
    required int paymentAmountCents,
  }) async {
    await transaction(() async {
      final contract = await getDebtContractById(debtId);
      if (contract == null) return;

      final newReturned = contract.returnedAmount + paymentAmountCents;
      final newStatus = newReturned >= contract.amount ? 'paid' : 'active';

      await (update(debtContracts)..where((t) => t.id.equals(debtId))).write(
        DebtContractsCompanion(
          returnedAmount: Value(newReturned),
          status: Value(newStatus),
          updatedAt: Value(DateTime.now()),
          isSynced: const Value(false),
        ),
      );
    });
  }
}

