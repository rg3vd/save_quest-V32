/// Phase 2 — N-Goals Architecture.
///
/// Input DTO for [DepositService.createDeposit]. Each [AllocationParams]
/// describes how much of a deposit's total amount should be allocated to
/// a single goal.
///
/// Validation rules (enforced in `DepositService._validateAllocations`):
///   - `goalId` must refer to an existing goal
///   - `amountInCents` must be > 0 (zero-amount allocations are filtered
///     out by the caller before constructing the DTO)
///   - No duplicate `goalId`s in the same call
///   - Sum of all `amountInCents` MUST equal the deposit's total amount
library;

class AllocationParams {
  final String goalId;
  final int amountInCents;

  const AllocationParams({
    required this.goalId,
    required this.amountInCents,
  });

  @override
  String toString() =>
      'AllocationParams(goalId: $goalId, amountInCents: $amountInCents)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AllocationParams &&
          runtimeType == other.runtimeType &&
          goalId == other.goalId &&
          amountInCents == other.amountInCents;

  @override
  int get hashCode => goalId.hashCode ^ amountInCents.hashCode;

  /// Build a 2-goal allocation list from the legacy `goalAPercent` API.
  ///
  /// Returns a list with 0, 1, or 2 entries (zero-amount allocations
  /// are filtered out so we don't pollute the `deposit_allocations`
  /// table with rows that carry no information).
  ///
  /// Mirrors the rounding behavior of the legacy SavingsNotifier:
  ///   - goalACents = round(totalCents * goalAPercent / 100)
  ///   - goalBCents = totalCents - goalACents  (no rounding drift)
  static List<AllocationParams> fromLegacyGoalAPercent({
    required int totalCents,
    required double goalAPercent,
    String goalAId = 'goal_a',
    String goalBId = 'goal_b',
  }) {
    final goalACents = (totalCents * goalAPercent / 100.0).round();
    final goalBCents = totalCents - goalACents;
    return [
      if (goalACents > 0)
        AllocationParams(goalId: goalAId, amountInCents: goalACents),
      if (goalBCents > 0)
        AllocationParams(goalId: goalBId, amountInCents: goalBCents),
    ];
  }
}

/// Error thrown by `DepositService._validateAllocations` when the sum
/// of allocations does not equal the deposit total.
class AllocationSumMismatchException implements Exception {
  final int expected;
  final int actual;
  final String message;
  AllocationSumMismatchException(this.expected, this.actual)
      : message = 'Allocation sum mismatch: expected $expected cents, '
            'got $actual cents';
  @override
  String toString() => 'AllocationSumMismatchException: $message';
}

/// Error thrown when an allocation references a goal that does not exist.
class UnknownGoalException implements Exception {
  final String goalId;
  const UnknownGoalException(this.goalId);
  @override
  String toString() => 'UnknownGoalException: no goal with id "$goalId"';
}

/// Error thrown when the same goalId appears more than once in an
/// allocation list.
class DuplicateAllocationException implements Exception {
  final String goalId;
  const DuplicateAllocationException(this.goalId);
  @override
  String toString() =>
      'DuplicateAllocationException: goalId "$goalId" appears multiple times';
}
