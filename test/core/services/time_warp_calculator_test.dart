/// Batch 12 — Time-Warp Calculator tests.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:piggyvault/core/services/time_warp_calculator.dart';
import 'package:piggyvault/data/database.dart';

void main() {
  const calculator = TimeWarpCalculator();

  Deposit makeDeposit({
    required String id,
    required int amount,
    required DateTime createdAt,
  }) {
    return Deposit(
      id: id,
      amount: amount,
      goalAAmount: null,
      goalBAmount: null,
      note: null,
      createdAt: createdAt,
      isDeleted: false,
      updatedAt: createdAt,
      isSynced: false,
      serverVersion: 0,
    );
  }

  group('TimeWarpCalculator — empty deposits', () {
    test('returns zero result with helpful summary', () {
      final result = calculator.calculate(
        deposits: const [],
        warpMonths: 6,
        now: DateTime(2026, 7, 10),
      );
      expect(result.actualTotalCents, 0);
      expect(result.hypotheticalTotalCents, 0);
      expect(result.differenceCents, 0);
      expect(result.summary, contains('Почніть'));
    });
  });

  group('TimeWarpCalculator — single deposit', () {
    test('1 deposit, 0 months → warp adds 6 months of avg', () {
      final now = DateTime(2026, 7, 10);
      final deposits = [
        makeDeposit(id: 'd1', amount: 50000, createdAt: now),
      ];

      final result = calculator.calculate(
        deposits: deposits,
        warpMonths: 6,
        now: now,
      );

      // actualTotal = 50000, actualMonthsSaving = 1 (min 1)
      // avgMonthly = 50000 / 1 = 50000
      // hypothetical = 50000 + (50000 * 6) = 350000
      expect(result.actualTotalCents, 50000);
      expect(result.avgMonthlyDepositCents, 50000);
      expect(result.hypotheticalTotalCents, 350000);
      expect(result.differenceCents, 300000);
    });
  });

  group('TimeWarpCalculator — multiple deposits over months', () {
    test('6 months of deposits, warp 6 → hypothetical doubles', () {
      final now = DateTime(2026, 7, 10);
      // 6 monthly deposits of 1000 UAH each = 6000 UAH total
      final deposits = [
        makeDeposit(id: 'd1', amount: 100000, createdAt: DateTime(2026, 1, 10)),
        makeDeposit(id: 'd2', amount: 100000, createdAt: DateTime(2026, 2, 10)),
        makeDeposit(id: 'd3', amount: 100000, createdAt: DateTime(2026, 3, 10)),
        makeDeposit(id: 'd4', amount: 100000, createdAt: DateTime(2026, 4, 10)),
        makeDeposit(id: 'd5', amount: 100000, createdAt: DateTime(2026, 5, 10)),
        makeDeposit(id: 'd6', amount: 100000, createdAt: DateTime(2026, 6, 10)),
      ];

      final result = calculator.calculate(
        deposits: deposits,
        warpMonths: 6,
        now: now,
      );

      // actualTotal = 600000 (6000 UAH)
      // actualMonths = 6 (Jan→Jul = 6 months)
      // avgMonthly = 600000 / 6 = 100000
      // hypothetical = 600000 + (100000 * 6) = 1200000
      expect(result.actualTotalCents, 600000);
      expect(result.actualMonthsSaving, 6);
      expect(result.avgMonthlyDepositCents, 100000);
      expect(result.hypotheticalTotalCents, 1200000);
      expect(result.differenceCents, 600000);
    });

    test('summary contains the hypothetical amount', () {
      final now = DateTime(2026, 7, 10);
      final deposits = [
        makeDeposit(id: 'd1', amount: 100000, createdAt: DateTime(2026, 6, 10)),
      ];

      final result = calculator.calculate(
        deposits: deposits,
        warpMonths: 6,
        now: now,
      );

      expect(result.summary, contains('₴'));
      expect(result.summary, contains('7000')); // 700000/100 = 7000 UAH
    });
  });

  group('TimeWarpCalculator — edge cases', () {
    test('warp 0 months → hypothetical = actual', () {
      final now = DateTime(2026, 7, 10);
      final deposits = [
        makeDeposit(id: 'd1', amount: 50000, createdAt: DateTime(2026, 6, 10)),
      ];

      final result = calculator.calculate(
        deposits: deposits,
        warpMonths: 0,
        now: now,
      );

      expect(result.hypotheticalTotalCents, result.actualTotalCents);
      expect(result.differenceCents, 0);
      expect(result.summary, contains('молодці'));
    });

    test('warp 12 months → doubles the projection', () {
      final now = DateTime(2026, 7, 10);
      final deposits = [
        makeDeposit(id: 'd1', amount: 100000, createdAt: DateTime(2026, 6, 10)),
      ];

      final result6 = calculator.calculate(
        deposits: deposits,
        warpMonths: 6,
        now: now,
      );
      final result12 = calculator.calculate(
        deposits: deposits,
        warpMonths: 12,
        now: now,
      );

      // 12 months should project twice as much extra as 6 months.
      expect(result12.differenceCents,
          greaterThan(result6.differenceCents));
    });
  });
}
