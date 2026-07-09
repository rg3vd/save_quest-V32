/// Batch 12 — Time-Warp Analytics (F33).
///
/// "What if I had started saving 6 months ago?"
///
/// Pure-function calculator that compares the user's actual savings
/// progress against a hypothetical scenario where they started earlier
/// with the same average deposit rate.
///
/// No AI calls, no network requests — 100% local calculation from
/// Drift deposit history.
library;

import '../../data/database.dart';

/// Result of a time-warp calculation.
class TimeWarpResult {
  /// Actual total saved (in kopecks).
  final int actualTotalCents;

  /// Hypothetical total if started [warpMonths] earlier.
  final int hypotheticalTotalCents;

  /// Difference (hypothetical - actual). Positive = user lost
  /// potential savings by starting late.
  final int differenceCents;

  /// Average monthly deposit (in kopecks), based on actual history.
  final int avgMonthlyDepositCents;

  /// Number of months the user has been saving.
  final int actualMonthsSaving;

  /// Number of months in the hypothetical scenario.
  final int warpMonths;

  /// Human-readable summary.
  final String summary;

  const TimeWarpResult({
    required this.actualTotalCents,
    required this.hypotheticalTotalCents,
    required this.differenceCents,
    required this.avgMonthlyDepositCents,
    required this.actualMonthsSaving,
    required this.warpMonths,
    required this.summary,
  });
}

/// Pure-function calculator. No I/O — takes deposit history as input.
class TimeWarpCalculator {
  const TimeWarpCalculator();

  /// Calculate the time-warp comparison.
  ///
  /// [deposits] — user's full deposit history (oldest first preferred).
  /// [warpMonths] — how many months back to project (default 6).
  /// [now] — current timestamp (for testing; defaults to DateTime.now()).
  TimeWarpResult calculate({
    required List<Deposit> deposits,
    int warpMonths = 6,
    DateTime? now,
  }) {
    final currentTime = now ?? DateTime.now();

    if (deposits.isEmpty) {
      return TimeWarpResult(
        actualTotalCents: 0,
        hypotheticalTotalCents: 0,
        differenceCents: 0,
        avgMonthlyDepositCents: 0,
        actualMonthsSaving: 0,
        warpMonths: warpMonths,
        summary: 'У вас ще немає внесків. Почніть заощаджувати сьогодні!',
      );
    }

    // Calculate actual total.
    final actualTotal = deposits.fold<int>(0, (sum, d) => sum + d.amount);

    // Find the earliest deposit date.
    final sortedDeposits = List<Deposit>.from(deposits)
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    final firstDepositDate = sortedDeposits.first.createdAt;

    // Calculate how many months the user has been saving.
    final actualMonths = _monthsBetween(firstDepositDate, currentTime);
    final actualMonthsSaving = actualMonths < 1 ? 1 : actualMonths;

    // Calculate average monthly deposit.
    final avgMonthly = (actualTotal / actualMonthsSaving).round();

    // Calculate hypothetical: if user started warpMonths earlier,
    // they would have warpMonths * avgMonthly more.
    final hypotheticalTotal = actualTotal + (avgMonthly * warpMonths);
    final difference = hypotheticalTotal - actualTotal;

    // Generate summary.
    final summary = _generateSummary(
      actualTotal: actualTotal,
      hypotheticalTotal: hypotheticalTotal,
      difference: difference,
      warpMonths: warpMonths,
    );

    return TimeWarpResult(
      actualTotalCents: actualTotal,
      hypotheticalTotalCents: hypotheticalTotal,
      differenceCents: difference,
      avgMonthlyDepositCents: avgMonthly,
      actualMonthsSaving: actualMonthsSaving,
      warpMonths: warpMonths,
      summary: summary,
    );
  }

  /// Calculate months between two dates (floor).
  int _monthsBetween(DateTime start, DateTime end) {
    final years = end.year - start.year;
    final months = end.month - start.month;
    return years * 12 + months;
  }

  String _generateSummary({
    required int actualTotal,
    required int hypotheticalTotal,
    required int difference,
    required int warpMonths,
  }) {
    final actualUah = (actualTotal / 100).toStringAsFixed(0);
    final hypoUah = (hypotheticalTotal / 100).toStringAsFixed(0);
    final diffUah = (difference / 100).toStringAsFixed(0);

    if (difference <= 0) {
      return 'Якби ви почали на $warpMonths міс раніше, ви б мали стільки ж. '
          'Ви молодці!';
    }

    return 'Якби ви почали на $warpMonths міс раніше, ви б мали $hypoUah ₴ '
        'замість $actualUah ₴. Це на $diffUah ₴ більше! '
        'Краще пізно ніж ніколи — продовжуйте!';
  }
}
