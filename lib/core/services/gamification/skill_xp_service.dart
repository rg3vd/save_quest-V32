/// Skill-specific XP (Hacker / Magnate / Resilience) — extracted from
/// SavingsNotifier (Phase 1 refactor).
///
/// All three skill XP pools used to be computed inline (SavingsNotifier
/// lines 197-216). This service isolates that logic so it can be tested
/// and reused without a DB transaction.
library;

/// Context in which the deposit was made — affects which skill XP fires.
/// Mirrors `ActionContext` from savings_notifier.dart; duplicated here to
/// avoid a circular import (savings_notifier imports this service).
enum SkillXpContext { standard, cli, bounty, recovery }

class SkillXpBreakdown {
  final int hackerXp;
  final int magnateXp;
  final int resilienceXp;
  const SkillXpBreakdown({
    required this.hackerXp,
    required this.magnateXp,
    required this.resilienceXp,
  });
}

class SkillXpService {
  const SkillXpService();

  /// Compute skill XP gained for this deposit.
  ///
  /// - [totalCents]: deposit amount in kopecks.
  /// - [context]: where the deposit originated.
  /// - [newStreak]: post-deposit streak count.
  ///
  /// Magnate XP rules (legacy, lines 205-211):
  ///   - >= 500 UAH (50000 cents) → +250 base
  ///   - >= 100 UAH (10000 cents) → +100 base
  ///   - +1 XP per 5 UAH (500 cents)
  ///
  /// Resilience XP rules (legacy, lines 213-216):
  ///   - context.recovery → +200
  ///   - newStreak > 1 && newStreak % 7 == 0 → +100 (weekly bonus)
  ///   - newStreak >= 30 → +50 (daily passive)
  SkillXpBreakdown compute({
    required int totalCents,
    required SkillXpContext context,
    required int newStreak,
  }) {
    int hacker = 0;
    int magnate = 0;
    int resilience = 0;

    // Hacker XP
    if (context == SkillXpContext.cli) hacker += 150;
    if (context == SkillXpContext.bounty) hacker += 300;

    // Magnate XP
    if (totalCents >= 50000) {
      magnate += 250;
    } else if (totalCents >= 10000) {
      magnate += 100;
    }
    magnate += totalCents ~/ 500;

    // Resilience XP
    if (context == SkillXpContext.recovery) resilience += 200;
    if (newStreak > 1 && newStreak % 7 == 0) resilience += 100;
    if (newStreak >= 30) resilience += 50;

    return SkillXpBreakdown(
      hackerXp: hacker,
      magnateXp: magnate,
      resilienceXp: resilience,
    );
  }
}
