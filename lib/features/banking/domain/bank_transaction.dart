/// Batch 14 — Banking domain entities.
///
/// Pure Dart — no Drift, no platform imports. These are the domain
/// models used by the banking feature. The Drift table definition
/// lives in `data/bank_transactions_table.dart` (added to database.dart
/// when the feature is enabled).
library;

/// A bank transaction imported from Monobank / PrivatBank API.
class BankTransaction {
  /// Unique transaction ID from the bank API.
  final String id;

  /// Amount in kopecks. Negative = expense, positive = income.
  final int amountCents;

  /// Transaction description (merchant name, transfer note).
  final String description;

  /// MCC (Merchant Category Code) — 4-digit ISO 18245 code.
  /// Used for auto-categorization. Null if bank doesn't provide.
  final int? mcc;

  /// Auto-categorized spending category (derived from MCC).
  final String? category;

  /// Transaction timestamp (from bank API).
  final DateTime timestamp;

  /// Bank source: 'monobank' or 'privatbank'.
  final String bankSource;

  /// Whether this transaction has been linked to a PiggyVault deposit.
  final bool isLinkedToDeposit;

  const BankTransaction({
    required this.id,
    required this.amountCents,
    required this.description,
    this.mcc,
    this.category,
    required this.timestamp,
    required this.bankSource,
    this.isLinkedToDeposit = false,
  });

  /// True if this is an expense (money leaving the account).
  bool get isExpense => amountCents < 0;

  /// True if this is income (money entering the account).
  bool get isIncome => amountCents > 0;

  /// Absolute amount in display units (UAH).
  double get amountUah => (amountCents.abs() / 100);

  BankTransaction copyWith({
    String? id,
    int? amountCents,
    String? description,
    int? mcc,
    String? category,
    DateTime? timestamp,
    String? bankSource,
    bool? isLinkedToDeposit,
  }) {
    return BankTransaction(
      id: id ?? this.id,
      amountCents: amountCents ?? this.amountCents,
      description: description ?? this.description,
      mcc: mcc ?? this.mcc,
      category: category ?? this.category,
      timestamp: timestamp ?? this.timestamp,
      bankSource: bankSource ?? this.bankSource,
      isLinkedToDeposit: isLinkedToDeposit ?? this.isLinkedToDeposit,
    );
  }
}

/// Bank provider types.
enum BankProvider {
  monobank,
  privatbank,
}

/// Extension for BankProvider with display names + API endpoints.
extension BankProviderX on BankProvider {
  String get displayName {
    switch (this) {
      case BankProvider.monobank:
        return 'Monobank';
      case BankProvider.privatbank:
        return 'PrivatBank';
    }
  }

  /// Base API URL for statement/transaction fetching.
  String get apiBaseUrl {
    switch (this) {
      case BankProvider.monobank:
        return 'https://api.monobank.ua/personal';
      case BankProvider.privatbank:
        return 'https://api.privatbank.ua/v1';
    }
  }

  /// Whether this provider uses OAuth (PrivatBank) vs token (Monobank).
  bool get usesOAuth => this == BankProvider.privatbank;
}
