/// Lending Data Integration tests.
///
/// Tests the full Lending flow against an in-memory Drift DB:
///   Create Debt → Add Payment → Verify returnedAmount → Close Debt
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:uuid/uuid.dart';
import 'package:piggyvault/data/database.dart';
import 'package:piggyvault/features/lending/data/lending_repository_impl.dart';
import 'package:piggyvault/features/lending/domain/lending_entities.dart';

void main() {
  late AppDatabase db;
  late LendingRepositoryImpl repo;

  setUp(() async {
    db = AppDatabase.connect(NativeDatabase.memory());

    // Seed a user profile (required for creditorId).
    final now = DateTime.now();
    await db.insertUserProfile(UserProfile(
      id: 'test-user-uuid',
      xp: 0,
      level: 1,
      streakCount: 0,
      maxStreak: 0,
      freezeTokens: 0,
      skillPoints: 0,
      playerClass: null,
      currentTheme: 'default',
      avatarConfig: null,
      penaltyBalance: 0,
      hackerXp: 0,
      magnateXp: 0,
      resilienceXp: 0,
      lastBonusClaimDate: null,
      bonusStreak: 0,
      crystalsBalance: 0,
      lastDepositDate: null,
      createdAt: now,
      updatedAt: now,
      isSynced: false,
      serverVersion: 0,
    ));

    repo = LendingRepositoryImpl(db, uuid: const Uuid());
  });

  tearDown(() async => db.close());

  group('Lending flow — Create → Pay → Close', () {
    test('createDebt inserts a contract with status active', () async {
      final id = await repo.createDebt(
        debtorName: 'Максим',
        amountCents: 50000, // 500 ₴
        dueDate: DateTime.now().add(const Duration(days: 7)),
        note: 'На каву',
      );

      expect(id, isNotEmpty);

      final debt = await repo.getDebtById(id);
      expect(debt, isNotNull);
      expect(debt!.debtorName, 'Максим');
      expect(debt.amountCents, 50000);
      expect(debt.returnedAmountCents, 0);
      expect(debt.status, DebtStatus.active);
      expect(debt.note, 'На каву');
      expect(debt.isFullyReturned, isFalse);
      expect(debt.remainingCents, 50000);
    });

    test('addPayment updates returnedAmount', () async {
      final id = await repo.createDebt(
        debtorName: 'Олена',
        amountCents: 10000, // 100 ₴
      );

      // Pay 40 ₴ (partial).
      await repo.addPayment(debtId: id, amountCents: 4000);

      final debt = await repo.getDebtById(id);
      expect(debt!.returnedAmountCents, 4000);
      expect(debt.status, DebtStatus.active); // still active
      expect(debt.remainingCents, 6000);
      expect(debt.isFullyReturned, isFalse);
    });

    test('full payment auto-sets status to paid', () async {
      final id = await repo.createDebt(
        debtorName: 'Сергій',
        amountCents: 8000, // 80 ₴
      );

      // Pay full amount.
      await repo.addPayment(debtId: id, amountCents: 8000);

      final debt = await repo.getDebtById(id);
      expect(debt!.returnedAmountCents, 8000);
      expect(debt.status, DebtStatus.paid); // auto-set by applyDebtPayment
      expect(debt.isFullyReturned, isTrue);
      expect(debt.remainingCents, 0);
    });

    test('multiple partial payments accumulate', () async {
      final id = await repo.createDebt(
        debtorName: 'Тест',
        amountCents: 10000,
      );

      await repo.addPayment(debtId: id, amountCents: 3000);
      await repo.addPayment(debtId: id, amountCents: 3000);
      await repo.addPayment(debtId: id, amountCents: 4000);

      final debt = await repo.getDebtById(id);
      expect(debt!.returnedAmountCents, 10000);
      expect(debt.status, DebtStatus.paid);
    });

    test('closeDebt marks as paid with full returnedAmount', () async {
      final id = await repo.createDebt(
        debtorName: 'Тест',
        amountCents: 5000,
      );

      // No payments made, but user manually closes.
      await repo.closeDebt(id);

      final debt = await repo.getDebtById(id);
      expect(debt!.status, DebtStatus.paid);
      expect(debt.returnedAmountCents, 5000); // set to full amount
    });

    test('deleteDebt removes contract + payments', () async {
      final id = await repo.createDebt(
        debtorName: 'Тест',
        amountCents: 5000,
      );

      await repo.addPayment(debtId: id, amountCents: 2000);
      expect(await repo.getPaymentsForDebt(id), hasLength(1));

      await repo.deleteDebt(id);

      expect(await repo.getDebtById(id), isNull);
      expect(await repo.getPaymentsForDebt(id), isEmpty);
    });

    test('getPaymentsForDebt returns all payments sorted by paidAt desc', () async {
      final id = await repo.createDebt(
        debtorName: 'Тест',
        amountCents: 10000,
      );

      await repo.addPayment(debtId: id, amountCents: 3000);
      await Future.delayed(const Duration(milliseconds: 10));
      await repo.addPayment(debtId: id, amountCents: 5000);

      final payments = await repo.getPaymentsForDebt(id);
      expect(payments, hasLength(2));
      expect(payments.first.amountCents, 5000); // most recent first
      expect(payments.last.amountCents, 3000);
    });
  });

  group('Lending — overdue detection', () {
    test('refreshOverdueStatuses marks past-due debts as overdue', () async {
      // Create a debt with dueDate in the past.
      final id = await repo.createDebt(
        debtorName: 'Прострочено',
        amountCents: 5000,
        dueDate: DateTime.now().subtract(const Duration(days: 5)),
      );

      // Status should be 'active' initially.
      var debt = await repo.getDebtById(id);
      expect(debt!.status, DebtStatus.active);

      // Refresh.
      await repo.refreshOverdueStatuses();

      debt = await repo.getDebtById(id);
      expect(debt!.status, DebtStatus.overdue);
    });

    test('refreshOverdueStatuses does NOT touch paid debts', () async {
      final id = await repo.createDebt(
        debtorName: 'Повернуто',
        amountCents: 5000,
        dueDate: DateTime.now().subtract(const Duration(days: 5)),
      );

      await repo.closeDebt(id); // marks as paid
      await repo.refreshOverdueStatuses();

      final debt = await repo.getDebtById(id);
      expect(debt!.status, DebtStatus.paid); // unchanged
    });

    test('refreshOverdueStatuses does NOT touch future-due debts', () async {
      final id = await repo.createDebt(
        debtorName: 'Майбутнє',
        amountCents: 5000,
        dueDate: DateTime.now().add(const Duration(days: 30)),
      );

      await repo.refreshOverdueStatuses();

      final debt = await repo.getDebtById(id);
      expect(debt!.status, DebtStatus.active); // unchanged
    });
  });

  group('Lending — entity computed properties', () {
    test('progress is 0.5 when half returned', () async {
      final id = await repo.createDebt(
        debtorName: 'Тест',
        amountCents: 10000,
      );
      await repo.addPayment(debtId: id, amountCents: 5000);

      final debt = await repo.getDebtById(id);
      expect(debt!.progress, 0.5);
    });

    test('amountUah converts cents to UAH', () async {
      final id = await repo.createDebt(
        debtorName: 'Тест',
        amountCents: 25000,
      );
      final debt = await repo.getDebtById(id);
      expect(debt!.amountUah, 250.0);
    });

    test('remainingUah is correct after partial payment', () async {
      final id = await repo.createDebt(
        debtorName: 'Тест',
        amountCents: 10000,
      );
      await repo.addPayment(debtId: id, amountCents: 3000);
      final debt = await repo.getDebtById(id);
      expect(debt!.remainingUah, 70.0);
    });
  });

  group('Lending — streams', () {
    test('watchActiveDebts emits created debt', () async {
      final completer = Future<List<DebtContractEntity>>.delayed(
        const Duration(milliseconds: 100),
        () => repo.watchActiveDebts().first,
      );

      await repo.createDebt(debtorName: 'Стрім', amountCents: 5000);

      final debts = await completer;
      expect(debts, isNotEmpty);
      expect(debts.first.debtorName, 'Стрім');
    });
  });
}
