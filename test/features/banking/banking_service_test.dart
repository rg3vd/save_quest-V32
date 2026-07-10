/// Batch 14 — Banking service tests.
///
/// Tests MCC categorizer (pure function) + BankingService (with
/// StubBankDataSource).
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:piggyvault/features/banking/domain/bank_transaction.dart';
import 'package:piggyvault/features/banking/domain/mcc_categorizer.dart';
import 'package:piggyvault/features/banking/data/banking_service.dart';

void main() {
  // ── MccCategorizer (pure function) ──────────────────────────────

  group('MccCategorizer', () {
    const categorizer = MccCategorizer();

    test('5411 → groceries', () {
      final cat = categorizer.categorize(5411);
      expect(cat, isNotNull);
      expect(cat!.id, 'groceries');
      expect(cat.displayName, 'Продукти');
      expect(cat.emoji, '🛒');
      expect(cat.isEssential, isTrue);
    });

    test('5812 → dining', () {
      final cat = categorizer.categorize(5812);
      expect(cat, isNotNull);
      expect(cat!.id, 'dining');
      expect(cat.isEssential, isFalse);
    });

    test('5541 → transport (fuel)', () {
      final cat = categorizer.categorize(5541);
      expect(cat, isNotNull);
      expect(cat!.id, 'transport');
    });

    test('7832 → entertainment (cinema)', () {
      final cat = categorizer.categorize(7832);
      expect(cat, isNotNull);
      expect(cat!.id, 'entertainment');
      expect(cat.isEssential, isFalse);
    });

    test('5732 → electronics', () {
      final cat = categorizer.categorize(5732);
      expect(cat, isNotNull);
      expect(cat!.id, 'electronics');
    });

    test('5912 → health (pharmacy)', () {
      final cat = categorizer.categorize(5912);
      expect(cat, isNotNull);
      expect(cat!.id, 'health');
      expect(cat.isEssential, isTrue);
    });

    test('8211 → education', () {
      final cat = categorizer.categorize(8211);
      expect(cat, isNotNull);
      expect(cat!.id, 'education');
      expect(cat.isEssential, isTrue);
    });

    test('7011 → travel (hotel)', () {
      final cat = categorizer.categorize(7011);
      expect(cat, isNotNull);
      expect(cat!.id, 'travel');
    });

    test('6011 → cash (ATM)', () {
      final cat = categorizer.categorize(6011);
      expect(cat, isNotNull);
      expect(cat!.id, 'cash');
    });

    test('unknown MCC → null', () {
      expect(categorizer.categorize(9999), isNull);
    });

    test('null MCC → null', () {
      expect(categorizer.categorize(null), isNull);
    });

    test('other fallback exists', () {
      expect(MccCategorizer.other.id, 'other');
      expect(MccCategorizer.other.displayName, 'Інше');
    });
  });

  // ── BankTransaction data class ──────────────────────────────────

  group('BankTransaction', () {
    test('isExpense is true for negative amount', () {
      final expense = BankTransaction(
        id: 'e1',
        amountCents: -5000,
        description: 'Coffee',
        timestamp: DateTime(2026, 7, 10),
        bankSource: 'monobank',
      );
      expect(expense.isExpense, isTrue);
      expect(expense.isIncome, isFalse);
    });

    test('isExpense / isIncome', () {
      final now = DateTime(2026, 7, 10);
      final expense = BankTransaction(
        id: 'e1',
        amountCents: -5000,
        description: 'Coffee',
        timestamp: now,
        bankSource: 'monobank',
      );
      final income = BankTransaction(
        id: 'i1',
        amountCents: 50000,
        description: 'Salary',
        timestamp: now,
        bankSource: 'monobank',
      );

      expect(expense.isExpense, isTrue);
      expect(expense.isIncome, isFalse);
      expect(income.isIncome, isTrue);
      expect(income.isExpense, isFalse);
    });

    test('amountUah converts cents to UAH', () {
      final txn = BankTransaction(
        id: 't1',
        amountCents: -25000,
        description: 'Test',
        timestamp: DateTime(2026, 7, 10),
        bankSource: 'monobank',
      );
      expect(txn.amountUah, 250.0);
    });

    test('copyWith preserves unmodified fields', () {
      final now = DateTime(2026, 7, 10);
      final txn = BankTransaction(
        id: 't1',
        amountCents: -5000,
        description: 'Original',
        mcc: 5411,
        timestamp: now,
        bankSource: 'monobank',
      );
      final updated = txn.copyWith(isLinkedToDeposit: true);
      expect(updated.id, 't1');
      expect(updated.description, 'Original');
      expect(updated.mcc, 5411);
      expect(updated.isLinkedToDeposit, isTrue);
    });
  });

  // ── BankProvider ────────────────────────────────────────────────

  group('BankProvider', () {
    test('monobank display name', () {
      expect(BankProvider.monobank.displayName, 'Monobank');
    });

    test('privatbank uses OAuth', () {
      expect(BankProvider.privatbank.usesOAuth, isTrue);
      expect(BankProvider.monobank.usesOAuth, isFalse);
    });

    test('API base URLs are HTTPS', () {
      expect(BankProvider.monobank.apiBaseUrl, startsWith('https://'));
      expect(BankProvider.privatbank.apiBaseUrl, startsWith('https://'));
    });
  });

  // ── BankingService (with StubBankDataSource) ────────────────────

  group('BankingService — import + categorize', () {
    late StubBankDataSource datasource;
    late BankingService service;

    setUp(() {
      datasource = StubBankDataSource();
      service = BankingService(datasource: datasource);
    });

    test('importTransactions fetches + auto-categorizes', () async {
      final now = DateTime(2026, 7, 10);
      datasource.seedTransactions([
        BankTransaction(
            id: 't1', amountCents: -5000, description: 'Silpo',
            mcc: 5411, timestamp: now, bankSource: 'monobank'),
        BankTransaction(
            id: 't2', amountCents: -2000, description: 'Aroma Kava',
            mcc: 5812, timestamp: now, bankSource: 'monobank'),
        BankTransaction(
            id: 't3', amountCents: 50000, description: 'Salary',
            mcc: null, timestamp: now, bankSource: 'monobank'),
      ]);

      final count = await service.importTransactions(from: now.subtract(const Duration(days: 1)), to: now);
      expect(count, 3);

      final txns = await service.getTransactions();
      expect(txns[0].category, 'groceries');
      expect(txns[1].category, 'dining');
      expect(txns[2].category, isNull); // no MCC
    });

    test('importTransactions deduplicates on re-import', () async {
      final now = DateTime(2026, 7, 10);
      datasource.seedTransactions([
        BankTransaction(
            id: 't1', amountCents: -5000, description: 'Silpo',
            mcc: 5411, timestamp: now, bankSource: 'monobank'),
      ]);

      await service.importTransactions(from: now.subtract(const Duration(days: 1)), to: now);
      // Re-import same range.
      final count = await service.importTransactions(from: now.subtract(const Duration(days: 1)), to: now);
      expect(count, 0, reason: 'should not re-import existing transactions');
    });

    test('getTransactionsByCategory filters correctly', () async {
      final now = DateTime(2026, 7, 10);
      datasource.seedTransactions([
        BankTransaction(
            id: 't1', amountCents: -5000, description: 'Silpo',
            mcc: 5411, timestamp: now, bankSource: 'monobank'),
        BankTransaction(
            id: 't2', amountCents: -2000, description: 'Aroma',
            mcc: 5812, timestamp: now, bankSource: 'monobank'),
        BankTransaction(
            id: 't3', amountCents: -3000, description: 'Novus',
            mcc: 5411, timestamp: now, bankSource: 'monobank'),
      ]);

      await service.importTransactions(from: now.subtract(const Duration(days: 1)), to: now);
      final groceries = await service.getTransactionsByCategory('groceries');
      expect(groceries.length, 2);
    });

    test('linkToDeposit marks transaction', () async {
      final now = DateTime(2026, 7, 10);
      datasource.seedTransactions([
        BankTransaction(
            id: 't1', amountCents: -5000, description: 'Test',
            mcc: 5411, timestamp: now, bankSource: 'monobank'),
      ]);

      await service.importTransactions(from: now.subtract(const Duration(days: 1)), to: now);
      await service.linkToDeposit('t1');

      final txns = await service.getTransactions();
      expect(txns.first.isLinkedToDeposit, isTrue);
    });

    test('disconnect clears cache', () async {
      final now = DateTime(2026, 7, 10);
      datasource.seedTransactions([
        BankTransaction(
            id: 't1', amountCents: -5000, description: 'Test',
            mcc: 5411, timestamp: now, bankSource: 'monobank'),
      ]);

      await service.importTransactions(from: now.subtract(const Duration(days: 1)), to: now);
      await service.disconnect();

      expect(await service.getTransactions(), isEmpty);
      expect(await datasource.isConfigured(), isFalse);
    });

    test('isEnabled returns datasource.isConfigured', () async {
      expect(await service.isEnabled(), isTrue);
      datasource.setConfigured(false);
      expect(await service.isEnabled(), isFalse);
    });
  });

  // ── SpendingSummary ─────────────────────────────────────────────

  group('BankingService — getSpendingSummary', () {
    late StubBankDataSource datasource;
    late BankingService service;

    setUp(() {
      datasource = StubBankDataSource();
      service = BankingService(datasource: datasource);
    });

    test('groups by category and sums amounts', () async {
      final now = DateTime(2026, 7, 10);
      datasource.seedTransactions([
        BankTransaction(
            id: 't1', amountCents: -5000, description: 'Silpo',
            mcc: 5411, timestamp: now, bankSource: 'monobank'),
        BankTransaction(
            id: 't2', amountCents: -3000, description: 'Novus',
            mcc: 5411, timestamp: now, bankSource: 'monobank'),
        BankTransaction(
            id: 't3', amountCents: -2000, description: 'Aroma',
            mcc: 5812, timestamp: now, bankSource: 'monobank'),
      ]);

      await service.importTransactions(from: now.subtract(const Duration(days: 1)), to: now);
      final summary = await service.getSpendingSummary();

      expect(summary.length, 2);
      // Groceries: -5000 + -3000 = -8000 (sorted first, largest absolute).
      expect(summary.first.categoryId, 'groceries');
      expect(summary.first.totalSpentCents, -8000);
      expect(summary.first.transactionCount, 2);
    });
  });
}
