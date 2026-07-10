/// Achievement validation — Phase 1 refactor.
///
/// Promoted to an instance class with [AchievementService.validateRewards]
/// as instance method (was static). Static facade retained for backward
/// compatibility with SavingsNotifier.
///
/// Behavior is preserved 1:1 from the legacy implementation. Hardcoded
/// goal IDs `'goal_a'` / `'goal_b'` will be removed in Phase 2.
library;

import '../../../data/database.dart';
import '../../../features/gamification/models/reward_model.dart';

class AchievementService {
  const AchievementService();

  /// Validate all rewards against the current deposit context, persisting
  /// any newly-unlocked ones to the DB and returning the list of newly
  /// unlocked rewards (in declaration order from [allRewards]).
  ///
  /// Caller MUST invoke this inside the deposit transaction so that the
  /// achievement inserts roll back if the deposit fails.
  Future<List<Reward>> validateRewards({
    required AppDatabase db,
    required int newStreak,
    required int totalSavedCents,
    required int depositAmountCents,
    required int totalDepositsCount,
    required int depositsToday,
    required int currentLevel,
    required bool freezeUsed,
    required double goalAPercent,
    required DateTime now,
    required Set<String> unlockedIds,
  }) async {
    final List<Reward> newlyUnlocked = [];
    final goalA = await db.getGoalById('goal_a');
    final goalB = await db.getGoalById('goal_b');

    for (final reward in allRewards) {
      if (unlockedIds.contains(reward.id)) continue;

      bool meetsCriteria = false;
      switch (reward.id) {
        // --- Achievements ---
        case 'first_step':
          meetsCriteria = true;
          break;
        case 'cyber_saver_3':
          meetsCriteria = newStreak >= 3;
          break;
        case 'neon_streak_7':
          meetsCriteria = newStreak >= 7;
          break;
        case 'golden_flame_14':
          meetsCriteria = newStreak >= 14;
          break;
        case 'immortal_fire_30':
          meetsCriteria = newStreak >= 30;
          break;
        case 'halfway_ps5':
          if (goalA != null) {
            meetsCriteria =
                goalA.currentAmount >= (goalA.targetAmount ~/ 2);
          }
          break;
        case 'halfway_monitor':
          if (goalB != null) {
            meetsCriteria =
                goalB.currentAmount >= (goalB.targetAmount ~/ 2);
          }
          break;
        case 'ps5_acquired':
          if (goalA != null) {
            meetsCriteria = goalA.currentAmount >= goalA.targetAmount;
          }
          break;
        case 'monitor_acquired':
          if (goalB != null) {
            meetsCriteria = goalB.currentAmount >= goalB.targetAmount;
          }
          break;
        case 'split_master':
          meetsCriteria = goalAPercent == 50.0;
          break;
        case 'freeze_shield':
          meetsCriteria = freezeUsed;
          break;
        case 'xp_hoarder_1':
          meetsCriteria = currentLevel >= 5;
          break;
        case 'centurion':
          meetsCriteria = depositAmountCents >= 10000;
          break;

        // --- Badges ---
        case 'iron_wallet':
          meetsCriteria = newStreak >= 7;
          break;
        case 'corporate_magnate':
          meetsCriteria = totalSavedCents >= 1000000;
          break;
        case 'speed_runner':
          meetsCriteria = depositsToday >= 5;
          break;
      }

      if (meetsCriteria) {
        await db.unlockAchievement(reward.id);
        newlyUnlocked.add(reward);
      }
    }
    return newlyUnlocked;
  }

  // ----- Static facade (backward compat) -----
  // Note: Dart does not allow static + instance methods with the same
  // name in the same class, so the legacy static method is renamed to
  // `validateRewardsStatic`. SavingsNotifier has been updated to call
  // this renamed method.
  static const _facade = AchievementService();

  static Future<List<Reward>> validateRewardsStatic({
    required AppDatabase db,
    required int newStreak,
    required int totalSavedCents,
    required int depositAmountCents,
    required int totalDepositsCount,
    required int depositsToday,
    required int currentLevel,
    required bool freezeUsed,
    required double goalAPercent,
    required DateTime now,
    required Set<String> unlockedIds,
  }) =>
      _facade.validateRewards(
        db: db,
        newStreak: newStreak,
        totalSavedCents: totalSavedCents,
        depositAmountCents: depositAmountCents,
        totalDepositsCount: totalDepositsCount,
        depositsToday: depositsToday,
        currentLevel: currentLevel,
        freezeUsed: freezeUsed,
        goalAPercent: goalAPercent,
        now: now,
        unlockedIds: unlockedIds,
      );
}
