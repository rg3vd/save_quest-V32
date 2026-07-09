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
import 'deposit_result.dart';

/// Abstract interface — enables mocking in unit tests.
abstract interface class IDepositService {
  Future<DepositResult?> createDeposit({
    required double amount,
    required double goalAPercent,
    String? note,
    CyberEvent? activeEvent,
    ActionContext context = ActionContext.standard,
  });

  Future<bool> deleteDeposit(Deposit deposit);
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
  }) async {
    // --- Convert to minor units (kopecks) ---
    final int totalCents = displayToCents(amount);
    final int goalACents = (totalCents * goalAPercent / 100.0).round();
    final int goalBCents = totalCents - goalACents;

    final depositId = _uuid.v4();
    final now = DateTime.now();

    final deposit = Deposit(
      id: depositId,
      amount: totalCents,
      goalAAmount: goalACents,
      goalBAmount: goalBCents,
      note: note,
      createdAt: now,
      isDeleted: false,
    );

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

    await _db.transaction(() async {
      // 1. Save deposit and update goal balances
      await _db.saveDepositAndUpdateGoals(
        deposit: deposit,
        goalADelta: goalACents,
        goalBDelta: goalBCents,
      );

      // 2. Load or create user profile
      var profile = await _db.getUserProfile();
      profile ??= UserProfile(
        id: 1,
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

      // Total saved (legacy 2-goal hardcode — replaced in Phase 2)
      final goalANow = await _db.getGoalById('goal_a');
      final goalBNow = await _db.getGoalById('goal_b');
      int totalSavedCents = 0;
      if (goalANow != null) totalSavedCents += goalANow.currentAmount;
      if (goalBNow != null) totalSavedCents += goalBNow.currentAmount;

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
    await _db.softDeleteDepositAndUpdateGoals(
      depositId: deposit.id,
      goalAAmount: deposit.goalAAmount,
      goalBAmount: deposit.goalBAmount,
    );
    return true;
  }

  // ----- Helpers -----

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
