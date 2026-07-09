/// Streak calculation — Phase 1 refactor.
///
/// Promoted from a static-only class to an instance class so it can be
/// injected into [DepositService] and mocked in tests. Methods are pure
/// (no instance state), so a `const StreakService()` is the canonical
/// instance.
library;

import 'dart:math' as math;

class StreakService {
  const StreakService();

  /// Compute the new streak state after a deposit on `today`.
  ///
  /// Returns a map with keys: `streak`, `maxStreak`, `freezeUsed`,
  /// `freezeTokens`. Map is used (rather than a typed record) for
  /// backward compatibility with SavingsNotifier which destructures
  /// these keys directly.
  ///
  /// Behavior mirrors SavingsNotifier lines 134-146 verbatim:
  ///   - no previous deposit → streak = 1
  ///   - deposited today → no change
  ///   - deposited yesterday → streak + 1
  ///   - gap of 2+ days:
  ///     - if `resilience_shield` skill unlocked: shield grants ONE
  ///       free streak preservation even when freezeTokens = 0; if the
  ///       user also has freeze tokens, the token is NOT consumed
  ///       (shield takes precedence over token consumption).
  ///     - else if freeze tokens > 0: streak preserved, token consumed
  ///     - else streak resets to 1
  Map<String, dynamic> calculateStreak({
    required DateTime? lastDepositDate,
    required int currentStreak,
    required int maxStreak,
    required int freezeTokens,
    String? playerClass,
    Set<String> unlockedSkillIds = const {},
    DateTime? now,
  }) {
    final now_ = now ?? DateTime.now();
    final today = DateTime(now_.year, now_.month, now_.day);

    if (lastDepositDate == null) {
      return {
        'streak': 1,
        'maxStreak': math.max(1, maxStreak),
        'freezeUsed': false,
        'freezeTokens': freezeTokens,
      };
    }

    final last = DateTime(
        lastDepositDate.year, lastDepositDate.month, lastDepositDate.day);
    final difference = today.difference(last).inDays;

    if (difference == 0) {
      return {
        'streak': currentStreak,
        'maxStreak': maxStreak,
        'freezeUsed': false,
        'freezeTokens': freezeTokens,
      };
    } else if (difference == 1) {
      final newStreak = currentStreak + 1;
      return {
        'streak': newStreak,
        'maxStreak': math.max(newStreak, maxStreak),
        'freezeUsed': false,
        'freezeTokens': freezeTokens,
      };
    } else {
      final hasShield = unlockedSkillIds.contains('resilience_shield');
      final effectiveFreezes =
          hasShield ? math.max(1, freezeTokens) : freezeTokens;

      if (effectiveFreezes > 0) {
        final newStreak = currentStreak + 1;
        final actualConsume = !hasShield;
        return {
          'streak': newStreak,
          'maxStreak': math.max(newStreak, maxStreak),
          'freezeUsed': true,
          'freezeTokens': actualConsume ? freezeTokens - 1 : freezeTokens,
        };
      } else {
        return {
          'streak': 1,
          'maxStreak': maxStreak,
          'freezeUsed': false,
          'freezeTokens': freezeTokens,
        };
      }
    }
  }
}
