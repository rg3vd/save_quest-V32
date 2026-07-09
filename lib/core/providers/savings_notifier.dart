/// SavingsNotifier — Phase 1 refactored.
///
/// This file is now a thin coordinator. The actual deposit pipeline lives
/// in [DepositService]. A feature flag ([FeatureFlags.useNewDepositService])
/// gates which path runs:
///
///   - flag OFF (default): legacy inline pipeline (preserved verbatim
///     from the pre-refactor SavingsNotifier)
///   - flag ON: delegates to [IDepositService.createDeposit]
///
/// Once the new path has been validated in production for one release
/// cycle, the legacy pipeline will be deleted and the flag removed.
library;

import 'dart:math' as math;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'package:drift/drift.dart' as drift;
import '../../data/database.dart';
import '../providers/providers.dart';
import '../utils/money_utils.dart';
import '../../features/gamification/models/reward_model.dart';
import '../../core/models/avatar_config.dart';
import '../../features/gamification/providers/bounty_provider.dart';
import '../../features/gamification/providers/quest_provider.dart';
import '../services/gamification/xp_service.dart';
import '../services/gamification/streak_service.dart';
import '../services/gamification/achievement_service.dart';
import '../feature_flags/feature_flags.dart';
import '../providers/services_provider.dart';
import '../services/deposits/deposit_service.dart' show IDepositService;

// Re-export DepositResult and ActionContext so legacy imports
// `import '...savings_notifier.dart'` keep working unchanged.
export '../services/deposits/deposit_result.dart'
    show DepositResult, ActionContext;

class SavingsNotifier extends StateNotifier<AsyncValue<void>> {
  final AppDatabase _db;
  final Ref _ref;

  SavingsNotifier(this._db, this._ref) : super(const AsyncValue.data(null));

  // ==========================================
  // PUBLIC API — createDeposit
  // ==========================================
  Future<DepositResult?> createDeposit({
    required double amount,
    required double goalAPercent,
    String? note,
    CyberEvent? activeEvent,
    ActionContext context = ActionContext.standard,
  }) async {
    final flags = _ref.read(featureFlagsProvider);
    if (flags.useNewDepositService) {
      return _createDepositViaService(
        amount: amount,
        goalAPercent: goalAPercent,
        note: note,
        activeEvent: activeEvent,
        context: context,
      );
    }
    return _createDepositLegacy(
      amount: amount,
      goalAPercent: goalAPercent,
      note: note,
      activeEvent: activeEvent,
      context: context,
    );
  }

  // ==========================================
  // PUBLIC API — deleteDeposit
  // ==========================================
  Future<bool> deleteDeposit(Deposit deposit) async {
    final flags = _ref.read(featureFlagsProvider);
    if (flags.useNewDeleteDepositService) {
      final service = _ref.read(depositServiceProvider);
      state = const AsyncValue.loading();
      try {
        final ok = await service.deleteDeposit(deposit);
        state = const AsyncValue.data(null);
        return ok;
      } catch (e, stack) {
        state = AsyncValue.error(e, stack);
        rethrow;
      }
    }
    return _deleteDepositLegacy(deposit);
  }

  // ==========================================
  // NEW PATH — delegates to DepositService
  // ==========================================
  Future<DepositResult?> _createDepositViaService({
    required double amount,
    required double goalAPercent,
    String? note,
    CyberEvent? activeEvent,
    ActionContext context = ActionContext.standard,
  }) async {
    state = const AsyncValue.loading();
    try {
      final IDepositService service = _ref.read(depositServiceProvider);
      final result = await service.createDeposit(
        amount: amount,
        goalAPercent: goalAPercent,
        note: note,
        activeEvent: activeEvent,
        context: context,
      );

      if (result != null) {
        // Post-transaction side effects (kept in notifier so the service
        // stays free of Riverpod dependencies).
        await _ref.read(bountyProvider.notifier).checkDeposit(amount);
        _ref.read(questProvider.notifier).completeQuest('deposit_any');
      }

      state = const AsyncValue.data(null);
      return result;
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      rethrow;
    }
  }

  // ==========================================
  // LEGACY PATH — original God Method, preserved verbatim.
  // Will be removed once the feature flag is permanently enabled.
  // ==========================================
  Future<DepositResult?> _createDepositLegacy({
    required double amount,
    required double goalAPercent,
    String? note,
    CyberEvent? activeEvent,
    ActionContext context = ActionContext.standard,
  }) async {
    state = const AsyncValue.loading();
    try {
      // --- Convert to minor units (kopecks) ---
      final int totalCents = displayToCents(amount);
      final int goalACents = (totalCents * goalAPercent / 100.0).round();
      final int goalBCents = totalCents - goalACents;

      final depositId = const Uuid().v4();
      final now = DateTime.now();

      final deposit = Deposit(
        id: depositId,
        amount: totalCents,
        goalAAmount: goalACents,
        goalBAmount: goalBCents,
        note: note,
        createdAt: now,
        isDeleted: false,
        // Phase 3 — sync fields for new records.
        updatedAt: now,
        isSynced: false,
        serverVersion: 0,
      );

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
        await _db.saveDepositAndUpdateGoals(
          deposit: deposit,
          goalADelta: goalACents,
          goalBDelta: goalBCents,
        );

        var profile = await _db.getUserProfile();
        profile ??= UserProfile(
          id: const Uuid().v4(),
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

        final unlockedSkillList = await _db.getUnlockedSkills();
        final unlockedSkillIds = unlockedSkillList.map((s) => s.id).toSet();

        final streakResults = const StreakService().calculateStreak(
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

        double multiplier = const XpService().calculateStreakMultiplier(newStreak);
        if (activeEvent != null && activeEvent.isActive) {
          multiplier *= activeEvent.xpMultiplier;
        }

        xpGained = const XpService().calculateXpGained(
          baseAmount: 100,
          multiplier: multiplier,
          playerClass: profile.playerClass,
          hasXpBoostSkill: unlockedSkillIds.contains('magnate_xp_boost'),
        );

        double baseCritChance = profile.playerClass == 'mage' ? 0.25 : 0.10;
        if (unlockedSkillIds.contains('hacker_crit_boost')) {
          baseCritChance += 0.10;
        }
        isCritical = math.Random().nextDouble() < baseCritChance;
        bonusXp = isCritical ? xpGained : 0;

        var newXP = profile.xp + xpGained + bonusXp;
        var currentLevel = profile.level;
        leveledUp = false;

        while (newXP >= const XpService().xpRequiredForLevel(currentLevel)) {
          currentLevel++;
          leveledUp = true;
        }
        finalLevel = currentLevel;

        final finalFreezes = currentFreezes + (leveledUp ? 1 : 0);
        final levelUps = finalLevel - profile.level;
        final newSkillPoints = profile.skillPoints + levelUps;

        double creditsMulti = 1.0;
        if (activeEvent != null && activeEvent.isActive) {
          creditsMulti = activeEvent.creditsMultiplier;
        }
        earnedCredits = ((totalCents ~/ 1000) * creditsMulti).toInt();

        hackerXpInc = 0;
        magnateXpInc = 0;
        resilienceXpInc = 0;

        if (context == ActionContext.cli) hackerXpInc += 150;
        if (context == ActionContext.bounty) hackerXpInc += 300;

        if (totalCents >= 50000) {
          magnateXpInc += 250;
        } else if (totalCents >= 10000) {
          magnateXpInc += 100;
        }
        magnateXpInc += (totalCents ~/ 500);

        if (context == ActionContext.recovery) resilienceXpInc += 200;
        if (newStreak > 1 && newStreak % 7 == 0) resilienceXpInc += 100;
        if (newStreak >= 30) resilienceXpInc += 50;

        final existingConfig = profile.avatarConfig != null
            ? AvatarConfig.fromJson(profile.avatarConfig!)
            : const AvatarConfig();

        final goalANow = await _db.getGoalById('goal_a');
        final goalBNow = await _db.getGoalById('goal_b');
        int totalSavedCents = 0;
        if (goalANow != null) totalSavedCents += goalANow.currentAmount;
        if (goalBNow != null) totalSavedCents += goalBNow.currentAmount;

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

        final unlockedList = await _db.getUnlockedAchievements();
        final unlockedIds = unlockedList.map((e) => e.id).toSet();

        final rnd = math.Random().nextDouble();
        if (rnd < 0.05) {
          earnedLootbox = Lootbox(
              id: const Uuid().v4(),
              rarity: 'rare',
              isOpened: false,
              earnedAt: now,
              // Phase 3 — sync fields for new records.
              createdAt: now,
              updatedAt: now,
              isSynced: false,
              serverVersion: 0);
        } else if (rnd < 0.25) {
          earnedLootbox = Lootbox(
              id: const Uuid().v4(),
              rarity: 'common',
              isOpened: false,
              earnedAt: now,
              // Phase 3 — sync fields for new records.
              createdAt: now,
              updatedAt: now,
              isSynced: false,
              serverVersion: 0);
        }

        if (earnedLootbox != null) {
          await _db.into(_db.lootboxes).insert(earnedLootbox!);
        }

        final allDeps = await _db.getAllDeposits();
        newlyUnlocked = await AchievementService.validateRewardsStatic(
          db: _db,
          newStreak: newStreak,
          totalSavedCents: totalSavedCents,
          depositAmountCents: totalCents,
          totalDepositsCount: allDeps.length,
          depositsToday: 1,
          currentLevel: finalLevel,
          freezeUsed: freezeUsed,
          goalAPercent: goalAPercent,
          now: now,
          unlockedIds: unlockedIds,
        );

        final allNewBadges = [
          ...existingConfig.badges,
          ...newlyUnlocked
              .where((r) => r.type == RewardType.badge)
              .map((r) => r.id)
        ];

        final updatedConfig = existingConfig.copyWith(
          credits: existingConfig.credits + earnedCredits,
          badges: allNewBadges,
        );
        final newAvatarConfigJson = updatedConfig.toJson();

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
          avatarConfig: newAvatarConfigJson,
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
      });

      await _ref.read(bountyProvider.notifier).checkDeposit(amount);
      _ref.read(questProvider.notifier).completeQuest('deposit_any');

      state = const AsyncValue.data(null);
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
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      rethrow;
    }
  }

  // ==========================================
  // LEGACY PATH — deleteDeposit, preserved verbatim
  // ==========================================
  Future<bool> _deleteDepositLegacy(Deposit deposit) async {
    final now = DateTime.now();
    if (now.difference(deposit.createdAt).inHours >= 24) {
      return false;
    }

    state = const AsyncValue.loading();
    try {
      await _db.softDeleteDepositAndUpdateGoals(
        depositId: deposit.id,
        goalAAmount: deposit.goalAAmount ?? 0,
        goalBAmount: deposit.goalBAmount ?? 0,
      );
      state = const AsyncValue.data(null);
      return true;
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      rethrow;
    }
  }
}

final savingsNotifierProvider =
    StateNotifierProvider<SavingsNotifier, AsyncValue<void>>((ref) {
  return SavingsNotifier(ref.watch(databaseProvider), ref);
});
