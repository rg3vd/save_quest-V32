/// Result DTO for a successful deposit — extracted from
/// `lib/core/providers/savings_notifier.dart` (lines 22-54) as part of the
/// Phase 1 SavingsNotifier decomposition.
///
/// This file lives in `lib/core/services/deposits/` so the new
/// [DepositService] can return it without dragging in Riverpod / Notifier
/// dependencies. The legacy `savings_notifier.dart` re-exports this class
/// so existing call sites (`import '...savings_notifier.dart'`) keep working.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart' show AsyncValue;
import '../../../data/database.dart';
import '../../../features/gamification/models/reward_model.dart';

/// Context in which a deposit was made. Mirrors `ActionContext` from the
/// legacy savings_notifier.dart. Kept as a top-level enum so it can be
/// imported by DepositService without a circular dependency.
enum ActionContext {
  standard,
  cli, // CLI usage -> Hacker XP
  bounty, // AI Bounties -> Hacker XP
  recovery, // Paying penalties -> Resilience XP
}

class DepositResult {
  final Deposit deposit;
  final int xpGained;
  final bool leveledUp;
  final int newLevel;
  final int streakCount;
  final bool freezeUsed;
  final bool isCritical;
  final int bonusXp;
  final int earnedCredits;
  final Lootbox? earnedLootbox;
  final List<Reward> newlyUnlockedRewards;
  final int hackerXpGained;
  final int magnateXpGained;
  final int resilienceXpGained;

  DepositResult({
    required this.deposit,
    required this.xpGained,
    required this.leveledUp,
    required this.newLevel,
    required this.streakCount,
    required this.freezeUsed,
    required this.isCritical,
    required this.bonusXp,
    required this.earnedCredits,
    this.earnedLootbox,
    required this.newlyUnlockedRewards,
    required this.hackerXpGained,
    required this.magnateXpGained,
    required this.resilienceXpGained,
  });
}

/// Re-exported so legacy imports of `savings_notifier.dart` still see
/// `AsyncValue` if needed. Kept here as a marker only.
typedef DepositAsyncValue = AsyncValue<void>;
