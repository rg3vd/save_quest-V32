/// F25 Lending — Data layer: Drift repository implementation.
///
/// Maps Drift rows to domain entities. Offline-first (all reads/writes
/// go to Drift; sync handled separately by Phase 4 SyncQueueService).
library;

import 'package:uuid/uuid.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart';
import '../../../data/database.dart';
import '../../../core/providers/providers.dart';
import '../domain/lending_entities.dart';

class LendingRepositoryImpl implements ILendingRepository {
  final AppDatabase _db;
  final Uuid _uuid;

  LendingRepositoryImpl(this._db, {Uuid? uuid})
      : _uuid = uuid ?? const Uuid();

  @override
  Stream<List<DebtContractEntity>> watchActiveDebts() => _db
      .watchAllDebtContracts()
      .map((rows) =>
          rows.where((r) => r.status == 'active').map(_toEntity).toList());

  @override
  Stream<List<DebtContractEntity>> watchPaidDebts() => _db
      .watchAllDebtContracts()
      .map((rows) =>
          rows.where((r) => r.status == 'paid').map(_toEntity).toList());

  @override
  Stream<List<DebtContractEntity>> watchOverdueDebts() => _db
      .watchAllDebtContracts()
      .map((rows) =>
          rows.where((r) => r.status == 'overdue').map(_toEntity).toList());

  @override
  Future<DebtContractEntity?> getDebtById(String id) async {
    final row = await _db.getDebtContractById(id);
    return row != null ? _toEntity(row) : null;
  }

  @override
  Future<List<DebtPaymentEntity>> getPaymentsForDebt(String debtId) async {
    final rows = await _db.getPaymentsForDebt(debtId);
    return rows.map(_paymentToEntity).toList();
  }

  @override
  Future<String> createDebt({
    required String debtorName,
    required int amountCents,
    DateTime? dueDate,
    String? note,
  }) async {
    final now = DateTime.now();
    final id = _uuid.v4();

    final profile = await _db.getUserProfile();
    final creditorId = profile?.id ?? 'unknown-user';

    await _db.insertDebtContract(DebtContract(
      id: id,
      creditorId: creditorId,
      debtorName: debtorName,
      amount: amountCents,
      returnedAmount: 0,
      dueDate: dueDate,
      status: 'active',
      emojiReaction: null,
      note: note,
      createdAt: now,
      updatedAt: now,
      isSynced: false,
      serverVersion: 0,
    ));

    return id;
  }

  @override
  Future<void> addPayment({
    required String debtId,
    required int amountCents,
    String? note,
  }) async {
    final now = DateTime.now();
    final paymentId = _uuid.v4();

    await _db.transaction(() async {
      await _db.insertDebtPayment(DebtPayment(
        id: paymentId,
        debtId: debtId,
        amount: amountCents,
        paidAt: now,
        note: note,
        createdAt: now,
        updatedAt: now,
        isSynced: false,
        serverVersion: 0,
      ));

      await _db.applyDebtPayment(
        debtId: debtId,
        paymentAmountCents: amountCents,
      );
    });
  }

  @override
  Future<void> closeDebt(String debtId) async {
    final contract = await _db.getDebtContractById(debtId);
    if (contract == null) return;

    await (_db.update(_db.debtContracts)
          ..where((t) => t.id.equals(debtId)))
        .write(DebtContractsCompanion(
      status: const Value('paid'),
      returnedAmount: Value(contract.amount),
      updatedAt: Value(DateTime.now()),
      isSynced: const Value(false),
    ));
  }

  @override
  Future<void> deleteDebt(String debtId) async {
    await _db.transaction(() async {
      await (_db.delete(_db.debtPayments)
            ..where((t) => t.debtId.equals(debtId)))
          .go();
      await _db.deleteDebtContract(debtId);
    });
  }

  @override
  Future<void> refreshOverdueStatuses() async {
    final now = DateTime.now();
    final activeDebts = await _db.getDebtContractsByStatus('active');

    for (final debt in activeDebts) {
      if (debt.dueDate != null && debt.dueDate!.isBefore(now)) {
        await (_db.update(_db.debtContracts)
              ..where((t) => t.id.equals(debt.id)))
            .write(DebtContractsCompanion(
          status: const Value('overdue'),
          updatedAt: Value(now),
          isSynced: const Value(false),
        ));
      }
    }
  }

  DebtContractEntity _toEntity(DebtContract row) {
    return DebtContractEntity(
      id: row.id,
      creditorId: row.creditorId,
      debtorName: row.debtorName,
      amountCents: row.amount,
      returnedAmountCents: row.returnedAmount,
      dueDate: row.dueDate,
      status: DebtStatusX.fromString(row.status),
      note: row.note,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
    );
  }

  DebtPaymentEntity _paymentToEntity(DebtPayment row) {
    return DebtPaymentEntity(
      id: row.id,
      debtId: row.debtId,
      amountCents: row.amount,
      paidAt: row.paidAt,
      note: row.note,
    );
  }
}

final lendingRepositoryProvider = Provider<ILendingRepository>((ref) {
  final db = ref.watch(databaseProvider);
  return LendingRepositoryImpl(db);
});
