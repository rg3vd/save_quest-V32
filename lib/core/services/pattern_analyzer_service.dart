/// Batch 13 — Pattern Analyzer Service (F30).
///
/// Analyzes deposit patterns from Drift history to identify spending
/// habits, consistency, and trends. Pure functions — no I/O, no
/// network calls, trivially testable.
///
/// Used by [CoachAdviceGenerator] to produce personalized advice
/// WITHOUT calling OpenRouter. The AI is only a fallback for complex
/// queries; basic pattern-based advice is 100% local.
library;

import '../../data/database.dart';

/// Analyzed spending pattern snapshot.
class SpendingPattern {
  /// Average deposit amount in kopecks.
  final int avgDepositCents;

  /// Median deposit amount (less affected by outliers).
  final int medianDepositCents;

  /// Largest single deposit in kopecks.
  final int maxDepositCents;

  /// Smallest single deposit in kopecks.
  final int minDepositCents;

  /// Total number of deposits.
  final int totalDeposits;

  /// Total saved in kopecks.
  final int totalSavedCents;

  /// Deposits per week (0 if < 1 week of history).
  final double depositsPerWeek;

  /// Average days between deposits (0 if < 2 deposits).
  final double avgDaysBetweenDeposits;

  /// Days since last deposit (999 if never).
  final int daysSinceLastDeposit;

  /// Current streak count.
  final int currentStreak;

  /// Streak trend: 'increasing', 'stable', 'breaking', 'inactive'.
  final StreakTrend streakTrend;

  /// Goal ID that receives the most deposits.
  final String? preferredGoalId;

  /// Consistency score 0-100. Higher = more regular saver.
  final int consistencyScore;

  /// Whether the user is a new saver (< 3 deposits).
  final bool isNewSaver;

  /// Whether deposits are increasing in size over time.
  final bool depositsIncreasing;

  const SpendingPattern({
    required this.avgDepositCents,
    required this.medianDepositCents,
    required this.maxDepositCents,
    required this.minDepositCents,
    required this.totalDeposits,
    required this.totalSavedCents,
    required this.depositsPerWeek,
    required this.avgDaysBetweenDeposits,
    required this.daysSinceLastDeposit,
    required this.currentStreak,
    required this.streakTrend,
    this.preferredGoalId,
    required this.consistencyScore,
    required this.isNewSaver,
    required this.depositsIncreasing,
  });
}

/// Trend of the user's streak.
enum StreakTrend {
  /// Streak is growing (last deposit within 1-2 days of previous).
  increasing,

  /// Streak is stable (consistent deposits).
  stable,

  /// Streak is at risk (last deposit > 2 days ago but < 7).
  breaking,

  /// No active streak or no deposits.
  inactive,
}

/// Pure-function pattern analyzer. No I/O.
class PatternAnalyzerService {
  const PatternAnalyzerService();

  /// Analyze deposit history + user profile to produce a
  /// [SpendingPattern] snapshot.
  SpendingPattern analyze({
    required List<Deposit> deposits,
    required UserProfile profile,
    DateTime? now,
  }) {
    final currentTime = now ?? DateTime.now();

    if (deposits.isEmpty) {
      return const SpendingPattern(
        avgDepositCents: 0,
        medianDepositCents: 0,
        maxDepositCents: 0,
        minDepositCents: 0,
        totalDeposits: 0,
        totalSavedCents: 0,
        depositsPerWeek: 0,
        avgDaysBetweenDeposits: 0,
        daysSinceLastDeposit: 999,
        currentStreak: 0,
        streakTrend: StreakTrend.inactive,
        preferredGoalId: null,
        consistencyScore: 0,
        isNewSaver: true,
        depositsIncreasing: false,
      );
    }

    // Sort by date ascending for chronological analysis.
    final sorted = List<Deposit>.from(deposits)
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

    final amounts = sorted.map((d) => d.amount).toList();
    final totalSaved = amounts.fold<int>(0, (s, a) => s + a);
    final avgDeposit = (totalSaved / amounts.length).round();
    final medianDeposit = _median(amounts);
    final maxDeposit = amounts.reduce((a, b) => a > b ? a : b);
    final minDeposit = amounts.reduce((a, b) => a < b ? a : b);

    // Days since last deposit.
    final lastDeposit = sorted.last.createdAt;
    final daysSinceLast = currentTime.difference(lastDeposit).inDays;

    // Deposits per week.
    final firstDeposit = sorted.first.createdAt;
    final totalDays = currentTime.difference(firstDeposit).inDays;
    final weeks = (totalDays / 7).clamp(1, 9999);
    final depositsPerWeek = sorted.length / weeks;

    // Average days between deposits.
    double avgDaysBetween = 0;
    if (sorted.length >= 2) {
      int totalGap = 0;
      for (var i = 1; i < sorted.length; i++) {
        totalGap += sorted[i].createdAt.difference(sorted[i - 1].createdAt).inDays;
      }
      avgDaysBetween = totalGap / (sorted.length - 1);
    }

    // Streak trend.
    final streak = profile.streakCount;
    final streakTrend = _classifyStreakTrend(streak, daysSinceLast);

    // Preferred goal (which goal gets most deposits via goalAAmount).
    final preferredGoalId = _findPreferredGoal(sorted);

    // Consistency score.
    final consistency = _consistencyScore(
      depositsPerWeek: depositsPerWeek,
      avgDaysBetween: avgDaysBetween,
      streak: streak,
      totalDeposits: sorted.length,
    );

    // Deposits increasing?
    final depositsIncreasing = _areDepositsIncreasing(sorted);

    return SpendingPattern(
      avgDepositCents: avgDeposit,
      medianDepositCents: medianDeposit,
      maxDepositCents: maxDeposit,
      minDepositCents: minDeposit,
      totalDeposits: sorted.length,
      totalSavedCents: totalSaved,
      depositsPerWeek: depositsPerWeek,
      avgDaysBetweenDeposits: avgDaysBetween,
      daysSinceLastDeposit: daysSinceLast,
      currentStreak: streak,
      streakTrend: streakTrend,
      preferredGoalId: preferredGoalId,
      consistencyScore: consistency,
      isNewSaver: sorted.length < 3,
      depositsIncreasing: depositsIncreasing,
    );
  }

  int _median(List<int> sorted) {
    if (sorted.isEmpty) return 0;
    final copy = List<int>.from(sorted)..sort();
    final mid = copy.length ~/ 2;
    if (copy.length.isEven) {
      return ((copy[mid - 1] + copy[mid]) / 2).round();
    }
    return copy[mid];
  }

  StreakTrend _classifyStreakTrend(int streak, int daysSinceLast) {
    if (streak == 0) return StreakTrend.inactive;
    if (daysSinceLast > 7) return StreakTrend.inactive;
    if (daysSinceLast > 2) return StreakTrend.breaking;
    if (streak >= 7) return StreakTrend.stable;
    return StreakTrend.increasing;
  }

  String? _findPreferredGoal(List<Deposit> deposits) {
    final goalACount = deposits.where((d) => (d.goalAAmount ?? 0) > 0).length;
    final goalBCount = deposits.where((d) => (d.goalBAmount ?? 0) > 0).length;
    if (goalACount >= goalBCount && goalACount > 0) return 'goal_a';
    if (goalBCount > 0) return 'goal_b';
    return null;
  }

  int _consistencyScore({
    required double depositsPerWeek,
    required double avgDaysBetween,
    required int streak,
    required int totalDeposits,
  }) {
    int score = 0;

    // Frequency: 3+ deposits/week = 30 pts, 1-2 = 20, < 1 = 10.
    if (depositsPerWeek >= 3) {
      score += 30;
    } else if (depositsPerWeek >= 1) {
      score += 20;
    } else if (totalDeposits > 0) {
      score += 10;
    }

    // Regularity: avg 1-3 days between = 30, 4-7 = 20, > 7 = 10.
    if (avgDaysBetween > 0 && avgDaysBetween <= 3) {
      score += 30;
    } else if (avgDaysBetween > 0 && avgDaysBetween <= 7) {
      score += 20;
    } else if (totalDeposits >= 2) {
      score += 10;
    }

    // Streak: 30+ = 40, 14+ = 30, 7+ = 20, 3+ = 10, < 3 = 0.
    if (streak >= 30) {
      score += 40;
    } else if (streak >= 14) {
      score += 30;
    } else if (streak >= 7) {
      score += 20;
    } else if (streak >= 3) {
      score += 10;
    }

    return score.clamp(0, 100);
  }

  bool _areDepositsIncreasing(List<Deposit> sorted) {
    if (sorted.length < 4) return false;
    final half = sorted.length ~/ 2;
    final firstHalfAvg =
        sorted.sublist(0, half).fold<int>(0, (s, d) => s + d.amount) / half;
    final secondHalfAvg =
        sorted.sublist(half).fold<int>(0, (s, d) => s + d.amount) / (sorted.length - half);
    return secondHalfAvg > firstHalfAvg * 1.1; // 10% increase threshold
  }
}
