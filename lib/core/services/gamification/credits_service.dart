/// Cyber-Market Credits + Avatar badge accumulation — extracted from
/// SavingsNotifier (Phase 1 refactor).
///
/// Two responsibilities:
///   1. Compute credits earned for a deposit (legacy lines 187-194).
///   2. Merge newly-unlocked badge reward IDs into the existing
///      [AvatarConfig.badges] list (legacy lines 279-289).
library;

import '../../models/avatar_config.dart';
import '../../../features/gamification/models/reward_model.dart';
import '../../providers/events_notifier.dart' show CyberEvent;

class CreditsComputation {
  final int credits;
  const CreditsComputation(this.credits);
}

class CreditsService {
  const CreditsService();

  /// Compute credits earned for this deposit.
  ///
  /// Rule (legacy lines 187-194):
  ///   - 1 Credit per 10 UAH (= 1000 kopecks) of deposit amount
  ///   - Multiplied by the active Cyber-Event's [CyberEvent.creditsMultiplier]
  int compute({
    required int totalCents,
    CyberEvent? activeEvent,
  }) {
    double multiplier = 1.0;
    if (activeEvent != null && activeEvent.isActive) {
      multiplier = activeEvent.creditsMultiplier;
    }
    return ((totalCents ~/ 1000) * multiplier).toInt();
  }

  /// Produce a new [AvatarConfig] with credits added and any newly-unlocked
  /// badges merged into the existing badge list. Badges already present are
  /// not duplicated.
  ///
  /// Mirrors SavingsNotifier lines 279-289.
  AvatarConfig applyCreditsAndBadges({
    required AvatarConfig existing,
    required int earnedCredits,
    required List<Reward> newlyUnlockedRewards,
  }) {
    final newBadgeIds = newlyUnlockedRewards
        .where((r) => r.type == RewardType.badge)
        .map((r) => r.id)
        .toList();

    final mergedBadges = <String>[...existing.badges];
    for (final id in newBadgeIds) {
      if (!mergedBadges.contains(id)) {
        mergedBadges.add(id);
      }
    }

    return existing.copyWith(
      credits: existing.credits + earnedCredits,
      badges: mergedBadges,
    );
  }
}
