/// Deposit orchestration service — Phase 1 refactor.
///
/// Replaces the inline `SavingsNotifier.createDeposit` God Method with
/// a thin coordinator that delegates to:
///   - [StreakService] for streak math
///   - [XpService] for XP curve / multiplier
///   - [CriticalHitService] for crit roll
///   - [LevelService] for level-up walk
///   - [SkillXpService] for hacker/magnate/resilience XP
///   - [CreditsService] for credits + badge merge
///   - [LootboxService] for lootbox drop
///   - [AchievementService] for reward validation
///
/// The whole flow runs inside a single Drift transaction so the deposit,
/// profile update, lootbox insert, and achievement unlocks either all
/// commit or all roll back — matching the legacy atomicity guarantee
/// (SavingsNotifier lines 112-313).
library;

import 'dart:math' as math;
import 'package:drift/drift.dart' as drift;
import 'package:uuid/uuid.dart';

import '../../../data/database.dart';
import '../../../core/models/avatar_config.dart';
import '../../../core/utils/money_utils.dart';
import '../../../core/providers/events_notifier.dart' show CyberEvent;
import '../../../features/gamification/models/reward_model.dart';
import '../gamification/achievement_service.dart';
import '../gamification/critical_hit_service.dart';
import '../gamification/credits_service.dart';
import '../gamification/level_service.dart';
import '../gamification/lootbox_service.dart';
import '../gamification/skill_xp_service.dart';
import '../gamification/streak_service.dart';
import '../gamification/xp_service.dart';
import 'allocation_params.dart';
import 'deposit_result.dart';

/// Abstract interface — enables mocking in unit tests.
abstract interface class IDepositService {
  /// Legacy 2-goal API. Kept for backward compatibility with
  /// SavingsNotifier and the existing deposit screen. Internally
  /// converts to a single-goal allocation list and delegates to
  /// [createDepositWithAllocations].
  Future<DepositResult?> createDeposit({
    required double amount,
    required double goalAPercent,
    String? note,
    CyberEvent? activeEvent,
    ActionContext context = ActionContext.standard,
  });

  /// Phase 2 — N-Goals API. Accepts an arbitrary list of allocations.
  ///
  /// Validation:
  ///   - All `goalId`s must refer to existing goals.
  ///   - No duplicate `goalId`s.
  ///   - Sum of all `amountInCents` MUST equal `amount * 100` (round half-up).
  ///
  /// Throws [AllocationSumMismatchException], [UnknownGoalException],
  /// or [DuplicateAllocationException] on validation failure.
  Future<DepositResult?> createDepositWithAllocations({
    required double amount,
    required List<AllocationParams> allocations,
    String? note,
    CyberEvent? activeEvent,
    ActionContext context = ActionContext.standard,
  });

  /// Phase 2 — delete by reading allocations from `deposit_allocations`
  /// table (no need to pass `goalAAmount`/`goalBAmount`).
  Future<bool> deleteDeposit(Deposit deposit);

  /// Phase 2 — delete by depositId. Reads the deposit row first, then
  /// delegates to [deleteDeposit].
  Future<bool> deleteDepositById(String depositId);
}

class DepositService implements IDepositService {
  final AppDatabase _db;
  final Uuid _uuid;
  final StreakService _streakService;
  final XpService _xpService;
  final CriticalHitService _criticalHitService;
  final LevelService _levelService;
  final SkillXpService _skillXpService;
  final CreditsService _creditsService;
  final LootboxService _lootboxService;
  final AchievementService _achievementService;
  // _random reserved for future use in deterministic test seeds; the
  // critical hit and lootbox rolls are delegated to their respective
  // services which hold their own Random instances.
  // ignore: unused_field
  final math.Random _random;

  DepositService({
    required AppDatabase db,
    Uuid? uuid,
    StreakService? streakService,
    XpService? xpService,
    CriticalHitService? criticalHitService,
    LevelService? levelService,
    SkillXpService? skillXpService,
    CreditsService? creditsService,
    LootboxService? lootboxService,
    AchievementService? achievementService,
    math.Random? random,
  })  : _db = db,
        _uuid = uuid ?? const Uuid(),
        _streakService = streakService ?? const StreakService(),
        _xpService = xpService ?? const XpService(),
        _criticalHitService = criticalHitService ?? CriticalHitService(),
        _levelService = levelService ?? LevelService(const XpService()),
        _skillXpService = skillXpService ?? const SkillXpService(),
        _creditsService = creditsService ?? const CreditsService(),
        _lootboxService = lootboxService ?? LootboxService(),
        _achievementService =
            achievementService ?? const AchievementService(),
        _random = random ?? math.Random();

  @override
  Future<DepositResult?> createDeposit({
    required double amount,
    required double goalAPercent,
    String? note,
    CyberEvent? activeEvent,
    ActionContext context = ActionContext.standard,
  }) {
    // Legacy 2-goal API: convert to a single allocation list and delegate
    // to the new N-Goals pipeline. Zero-amount allocations are filtered
    // out by `AllocationParams.fromLegacyGoalAPercent` so the
    // `deposit_allocations` table only contains rows that carry real
    // information.
    final totalCents = displayToCents(amount);
    final allocations = AllocationParams.fromLegacyGoalAPercent(
      totalCents: totalCents,
      goalAPercent: goalAPercent,
    );
    return createDepositWithAllocations(
      amount: amount,
      allocations: allocations,
      note: note,
      activeEvent: activeEvent,
      context: context,
    );
  }

  @override
  Future<DepositResult?> createDepositWithAllocations({
    required double amount,
    required List<AllocationParams> allocations,
    String? note,
    CyberEvent? activeEvent,
    ActionContext context = ActionContext.standard,
  }) async {
    // --- Convert to minor units (kopecks) ---
    final int totalCents = displayToCents(amount);

    // --- Validate allocations BEFORE touching the DB ---
    await _validateAllocations(allocations: allocations, totalCents: totalCents);

    final depositId = _uuid.v4();
    final now = DateTime.now();

    final deposit = Deposit(
      id: depositId,
      amount: totalCents,
      // Phase 2 — legacy columns are now nullable. They will be
      // populated by `saveDepositWithAllocations` for backward
      // compatibility with UI code that still reads them.
      goalAAmount: null,
      goalBAmount: null,
      note: note,
      createdAt: now,
      isDeleted: false,
      // Phase 3 — sync fields for new records.
      updatedAt: now,
      isSynced: false,
      serverVersion: 0,
    );

    // Build the allocation rows to insert alongside the deposit.
    final allocationRows = allocations
        .map((a) => DepositAllocation(
              id: _uuid.v4(),
              depositId: depositId,
              goalId: a.goalId,
              amount: a.amountInCents,
              createdAt: now,
              // Phase 3 — sync fields for new records.
              updatedAt: now,
              isSynced: false,
              serverVersion: 0,
            ))
        .toList();

    // ----- Transaction-scoped late vars -----
    late UserProfile updatedProfile;
    List<Reward> newlyUnlocked = [];
    late int xpGained;
    late bool leveledUp;
    late int finalLevel;
    late int newStreak;
    late bool freezeUsed;
    late bool isCritical;
    late int bonusXp;
    late int earnedCredits;
    late int hackerXpInc;
    late int magnateXpInc;
    late int resilienceXpInc;
    Lootbox? earnedLootbox;

    // Compute legacy goalAPercent for AchievementService (split_master
    // achievement requires exactly 50.0%). Derive from allocations:
    //   goalAPercent = (sum of goal_a allocations / total) * 100
    final goalASum = allocations
        .where((a) => a.goalId == 'goal_a')
        .fold<int>(0, (s, a) => s + a.amountInCents);
    final double goalAPercent =
        totalCents == 0 ? 0.0 : (goalASum / totalCents) * 100.0;

    await _db.transaction(() async {
      // 1. Save deposit + allocations + update goal balances (atomic).
      //    This method also dual-writes legacy goalAAmount/goalBAmount.
      await _db.saveDepositWithAllocations(
        deposit: deposit,
        allocations: allocationRows,
      );

      // 2. Load or create user profile
      var profile = await _db.getUserProfile();
      profile ??= UserProfile(
        id: _uuid.v4(),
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
        createdAt: now,
        updatedAt: now,
        isSynced: false,
        serverVersion: 0,
      );

      // 3. Load unlocked skills for bonus application
      final unlockedSkillList = await _db.getUnlockedSkills();
      final unlockedSkillIds = unlockedSkillList.map((s) => s.id).toSet();

      // 4. Streak calculation
      final streakResults = _streakService.calculateStreak(
        lastDepositDate: profile.lastDepositDate,
        currentStreak: profile.streakCount,
        maxStreak: profile.maxStreak,
        freezeTokens: profile.freezeTokens,
        playerClass: profile.playerClass,
        unlockedSkillIds: unlockedSkillIds,
      );

      newStreak = streakResults['streak'] as int;
      final maxStreak = streakResults['maxStreak'] as int;
      freezeUsed = streakResults['freezeUsed'] as bool;
      final currentFreezes = streakResults['freezeTokens'] as int;

      // 5. XP multiplier (streak + cyber-event)
      double multiplier = _xpService.calculateStreakMultiplier(newStreak);
      if (activeEvent != null && activeEvent.isActive) {
        multiplier *= activeEvent.xpMultiplier;
      }

      xpGained = _xpService.calculateXpGained(
        baseAmount: 100,
        multiplier: multiplier,
        playerClass: profile.playerClass,
        hasXpBoostSkill: unlockedSkillIds.contains('magnate_xp_boost'),
      );

      // Critical hit
      final critResult = _criticalHitService.evaluate(
        playerClass: profile.playerClass,
        hackerCritBoostUnlocked:
            unlockedSkillIds.contains('hacker_crit_boost'),
        baseXpGained: xpGained,
      );
      isCritical = critResult.isCritical;
      bonusXp = critResult.bonusXp;

      var newXP = profile.xp + xpGained + bonusXp;

      // Level-up
      final levelResult = _levelService.compute(
        currentLevel: profile.level,
        totalXp: newXP,
      );
      finalLevel = levelResult.newLevel;
      leveledUp = levelResult.leveledUp;

      final finalFreezes = currentFreezes + (leveledUp ? 1 : 0);
      final newSkillPoints = profile.skillPoints + levelResult.levelUps;

      // Cyber-Market Credits
      earnedCredits = _creditsService.compute(
        totalCents: totalCents,
        activeEvent: activeEvent,
      );

      // Skill XP breakdown
      final skillXp = _skillXpService.compute(
        totalCents: totalCents,
        context: _mapContext(context),
        newStreak: newStreak,
      );
      hackerXpInc = skillXp.hackerXp;
      magnateXpInc = skillXp.magnateXp;
      resilienceXpInc = skillXp.resilienceXp;

      // Avatar config + badge updates
      final existingConfig = profile.avatarConfig != null
          ? AvatarConfig.fromJson(profile.avatarConfig!)
          : const AvatarConfig();

      // Total saved — Phase 2: sum ALL goals' currentAmount, not just
      // goal_a and goal_b. This makes achievements like
      // `corporate_magnate` fire correctly when the user has 3+ goals.
      final allGoals = await _db.getAllGoals();
      int totalSavedCents =
          allGoals.fold<int>(0, (s, g) => s + g.currentAmount);

      // Squads update
      final squads = await _db.select(_db.squads).get();
      if (squads.isNotEmpty) {
        final squad = squads.first;
        await (_db.update(_db.squads)
              ..where((t) => t.id.equals(squad.id)))
            .write(
          SquadsCompanion(
              totalXp: drift.Value(squad.totalXp + xpGained + bonusXp)),
        );
      }

      // Lootbox drop
      final lootboxDrop = _lootboxService.evaluate(earnedAt: now);
      earnedLootbox = lootboxDrop.lootbox;
      if (earnedLootbox != null) {
        await _db.into(_db.lootboxes).insert(earnedLootbox!);
      }

      // Achievement validation
      final unlockedList = await _db.getUnlockedAchievements();
      final unlockedIds = unlockedList.map((e) => e.id).toSet();
      final allDeps = await _db.getAllDeposits();
      newlyUnlocked = await _achievementService.validateRewards(
        db: _db,
        newStreak: newStreak,
        totalSavedCents: totalSavedCents,
        depositAmountCents: totalCents,
        totalDepositsCount: allDeps.length,
        depositsToday: 1, // simplified — same as legacy
        currentLevel: finalLevel,
        freezeUsed: freezeUsed,
        goalAPercent: goalAPercent,
        now: now,
        unlockedIds: unlockedIds,
      );

      final updatedConfig = _creditsService.applyCreditsAndBadges(
        existing: existingConfig,
        earnedCredits: earnedCredits,
        newlyUnlockedRewards: newlyUnlocked,
      );

      updatedProfile = UserProfile(
        id: profile.id,
        xp: newXP,
        level: finalLevel,
        streakCount: newStreak,
        maxStreak: maxStreak,
        freezeTokens: finalFreezes,
        lastDepositDate: now,
        skillPoints: newSkillPoints,
        playerClass: profile.playerClass,
        currentTheme: profile.currentTheme,
        avatarConfig: updatedConfig.toJson(),
        penaltyBalance: profile.penaltyBalance,
        hackerXp: profile.hackerXp + hackerXpInc,
        magnateXp: profile.magnateXp + magnateXpInc,
        resilienceXp: profile.resilienceXp + resilienceXpInc,
        lastBonusClaimDate: profile.lastBonusClaimDate,
        bonusStreak: profile.bonusStreak,
        crystalsBalance: profile.crystalsBalance,
        createdAt: profile.createdAt,
        updatedAt: now,
        isSynced: false, // locally modified, needs re-push
        serverVersion: profile.serverVersion,
      );
      await _db.insertUserProfile(updatedProfile);
    }); // end transaction

    return DepositResult(
      deposit: deposit,
      xpGained: xpGained,
      leveledUp: leveledUp,
      newLevel: finalLevel,
      streakCount: newStreak,
      freezeUsed: freezeUsed,
      isCritical: isCritical,
      bonusXp: bonusXp,
      earnedCredits: earnedCredits,
      earnedLootbox: earnedLootbox,
      newlyUnlockedRewards: newlyUnlocked,
      hackerXpGained: hackerXpInc,
      magnateXpGained: magnateXpInc,
      resilienceXpGained: resilienceXpInc,
    );
  }

  @override
  Future<bool> deleteDeposit(Deposit deposit) async {
    final now = DateTime.now();
    if (now.difference(deposit.createdAt).inHours >= 24) {
      return false;
    }
    // Phase 2 — use the new allocations-aware delete which reads
    // amounts from `deposit_allocations` rather than the legacy columns.
    await _db.softDeleteDepositAndRevertAllocations(deposit.id);
    return true;
  }

  @override
  Future<bool> deleteDepositById(String depositId) async {
    // Read the deposit row to check the 24h window.
    final deposit = await (_db.select(_db.deposits)
          ..where((t) => t.id.equals(depositId)))
        .getSingleOrNull();
    if (deposit == null) return false;
    return deleteDeposit(deposit);
  }

  // ----- Helpers -----

  /// Validate that:
  ///   1. No allocation has amountInCents <= 0.
  ///   2. No duplicate goalId.
  ///   3. Sum of all amountInCents equals [totalCents].
  ///   4. All goalIds refer to existing goals.
  ///
  /// Throws [AllocationSumMismatchException], [DuplicateAllocationException],
  /// or [UnknownGoalException] on failure.
  ///
  /// Reads the goals table to validate goalIds — caller must invoke
  /// this OUTSIDE the deposit transaction so the validation failure
  /// aborts BEFORE any DB write.
  Future<void> _validateAllocations({
    required List<AllocationParams> allocations,
    required int totalCents,
  }) async {
    // (1) All amounts must be positive.
    for (final a in allocations) {
      if (a.amountInCents <= 0) {
        throw ArgumentError.value(
          a.amountInCents,
          'amountInCents',
          'must be > 0; filter out zero-amount allocations before calling',
        );
      }
    }

    // (2) No duplicate goalIds.
    final seenGoals = <String>{};
    for (final a in allocations) {
      if (!seenGoals.add(a.goalId)) {
        throw DuplicateAllocationException(a.goalId);
      }
    }

    // (3) Sum must equal total.
    final sum = allocations.fold<int>(0, (s, a) => s + a.amountInCents);
    if (sum != totalCents) {
      throw AllocationSumMismatchException(totalCents, sum);
    }

    // (4) All goalIds must exist in the goals table.
    if (allocations.isNotEmpty) {
      final allGoals = await _db.getAllGoals();
      final knownGoalIds = allGoals.map((g) => g.id).toSet();
      for (final a in allocations) {
        if (!knownGoalIds.contains(a.goalId)) {
          throw UnknownGoalException(a.goalId);
        }
      }
    }
  }

  SkillXpContext _mapContext(ActionContext ctx) {
    switch (ctx) {
      case ActionContext.standard:
        return SkillXpContext.standard;
      case ActionContext.cli:
        return SkillXpContext.cli;
      case ActionContext.bounty:
        return SkillXpContext.bounty;
      case ActionContext.recovery:
        return SkillXpContext.recovery;
    }
  }
}
