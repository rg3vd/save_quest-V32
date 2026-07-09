/// XP curve and gain calculation.
///
/// Phase 1 refactor: this is now an instance class so it can be injected
/// into [LevelService] and [DepositService]. The methods are pure (no
/// instance state), so a `const XpService()` is the canonical instance.
///
/// Legacy static call sites have been migrated to use the const instance
/// (`const XpService().xpRequiredForLevel(n)`) — see SavingsNotifier for
/// examples.
library;

import 'dart:math' as math;

class XpService {
  const XpService();

  /// Formula: XP required for level N = 1000 * N^1.5
  int xpRequiredForLevel(int level) {
    return (1000 * math.pow(level, 1.5)).toInt();
  }

  double calculateStreakMultiplier(int streak) {
    if (streak >= 30) return 1.5;
    if (streak >= 14) return 1.3;
    if (streak >= 7) return 1.2;
    if (streak >= 3) return 1.1;
    return 1.0;
  }

  int calculateXpGained({
    required int baseAmount,
    required double multiplier,
    String? playerClass,
    bool hasXpBoostSkill = false,
  }) {
    int xp = (baseAmount * multiplier).toInt();

    if (playerClass == 'warrior') {
      xp = (xp * 1.10).toInt();
    } else if (playerClass == 'rogue') {
      xp += 25;
    }

    if (hasXpBoostSkill) {
      xp = (xp * 1.05).toInt();
    }

    return xp;
  }
}
