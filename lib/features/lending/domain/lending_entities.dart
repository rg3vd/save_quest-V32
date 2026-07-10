/// F25 Lending — Domain entities.
///
/// Pure Dart entities for the lending module. No Drift dependency.
library;

/// Status of a debt contract.
enum DebtStatus { active, paid, overdue }

extension DebtStatusX on DebtStatus {
  String get value {
    switch (this) {
      case DebtStatus.active:
        return 'active';
      case DebtStatus.paid:
        return 'paid';
      case DebtStatus.overdue:
        return 'overdue';
    }
  }

  static DebtStatus fromString(String s) {
    switch (s) {
      case 'paid':
        return DebtStatus.paid;
      case 'overdue':
        return DebtStatus.overdue;
      default:
        return DebtStatus.active;
    }
  }
}

/// Domain entity for a debt contract.
class DebtContractEntity {
  final String id;
  final String creditorId;
  final String debtorName;
  final int amountCents;
  final int returnedAmountCents;
  final DateTime? dueDate;
  final DebtStatus status;
  final String? note;
  final DateTime createdAt;
  final DateTime? updatedAt;

  const DebtContractEntity({
    required this.id,
    required this.creditorId,
    required this.debtorName,
    required this.amountCents,
    required this.returnedAmountCents,
    required this.dueDate,
    required this.status,
    required this.note,
    required this.createdAt,
    required this.updatedAt,
  });

  int get remainingCents => amountCents - returnedAmountCents;
  double get progress =>
      amountCents > 0 ? returnedAmountCents / amountCents : 0;
  bool get isFullyReturned => returnedAmountCents >= amountCents;
  double get amountUah => amountCents / 100;
  double get returnedUah => returnedAmountCents / 100;
  double get remainingUah => remainingCents / 100;
}

/// Domain entity for a debt payment.
class DebtPaymentEntity {
  final String id;
  final String debtId;
  final int amountCents;
  final DateTime paidAt;
  final String? note;

  const DebtPaymentEntity({
    required this.id,
    required this.debtId,
    required this.amountCents,
    required this.paidAt,
    required this.note,
  });

  double get amountUah => amountCents / 100;
}

/// Abstract repository contract.
abstract class ILendingRepository {
  Stream<List<DebtContractEntity>> watchActiveDebts();
  Stream<List<DebtContractEntity>> watchPaidDebts();
  Stream<List<DebtContractEntity>> watchOverdueDebts();
  Future<DebtContractEntity?> getDebtById(String id);
  Future<List<DebtPaymentEntity>> getPaymentsForDebt(String debtId);
  Future<String> createDebt({
    required String debtorName,
    required int amountCents,
    DateTime? dueDate,
    String? note,
  });
  Future<void> addPayment({
    required String debtId,
    required int amountCents,
    String? note,
  });
  Future<void> closeDebt(String debtId);
  Future<void> deleteDebt(String debtId);
  /// Recalculate overdue status for all active debts.
  Future<void> refreshOverdueStatuses();
}
