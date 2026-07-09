/// Critical-hit logic — extracted from SavingsNotifier (Phase 1 refactor).
///
/// Decides whether a deposit crits and computes the bonus XP. Behavior must
/// match SavingsNotifier lines 163-170 exactly until feature-flag cutover.
library;

import 'dart:math' as math;

class CriticalHitResult {
  final bool isCritical;
  final int bonusXp;
  const CriticalHitResult({required this.isCritical, required this.bonusXp});
}

class CriticalHitService {
  final math.Random _random;

  CriticalHitService({math.Random? random})
      : _random = random ?? math.Random();

  /// Evaluate a critical hit for this deposit.
  ///
  /// - [playerClass]: `'mage'` gets 25% base crit, everyone else 10%.
  /// - [hackerCritBoostUnlocked]: +10% crit chance from skill tree.
  /// - [baseXpGained]: the XP amount that would be doubled on crit.
  CriticalHitResult evaluate({
    required String? playerClass,
    required bool hackerCritBoostUnlocked,
    required int baseXpGained,
  }) {
    double critChance = playerClass == 'mage' ? 0.25 : 0.10;
    if (hackerCritBoostUnlocked) {
      critChance += 0.10;
    }
    final isCritical = _random.nextDouble() < critChance;
    return CriticalHitResult(
      isCritical: isCritical,
      bonusXp: isCritical ? baseXpGained : 0,
    );
  }
}
