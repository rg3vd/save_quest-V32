/// Batch 14 — Banking abstract datasource + service.
///
/// Abstract contract for bank API integration. Implementations:
///   - [MonobankDataSource] (production, scaffolded — needs http + token)
///   - [PrivatbankDataSource] (production, scaffolded — needs OAuth2)
///   - [StubBankDataSource] (tests — returns canned transactions)
///
/// Security:
///   - Bank API tokens are stored ONLY in flutter_secure_storage.
///   - Tokens are NEVER logged, NEVER included in backups.
///   - The service reads the token from secure storage on each request
///     and does NOT cache it in memory longer than the HTTP call.
///   - OAuth flow (PrivatBank) uses PKCE + redirect URI via custom
///     tab/browser. The auth code is exchanged for a token server-side
///     via Cloud Functions proxy (to avoid exposing client_secret).
///
/// Feature flag:
///   - `bankingEnabled` defaults to false. User must explicitly enable
///     in Settings and provide their own API token.
library;

import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/security/secure_storage_service.dart';
import '../../../core/security/security_providers.dart';
import 'domain/bank_transaction.dart';
import 'domain/mcc_categorizer.dart';

/// Abstract datasource for fetching transactions from a bank API.
abstract class IBankDataSource {
  /// Bank provider type.
  BankProvider get provider;

  /// Whether this datasource is configured (has a valid token).
  Future<bool> isConfigured();

  /// Fetch transactions for the given date range.
  ///
  /// [from] / [to] — inclusive date range.
  /// Returns empty list if no transactions found.
  ///
  /// Throws [BankApiException] on API error (auth, rate limit, network).
  Future<List<BankTransaction>> fetchTransactions({
    required DateTime from,
    required DateTime to,
  });

  /// Test the API connection (e.g. fetch balance).
  /// Returns true if the token is valid.
  Future<bool> testConnection();

  /// Revoke the stored token (for "disconnect bank" flow).
  Future<void> disconnect();
}

/// Abstract contract for the banking service.
abstract class IBankingService {
  /// Whether banking is enabled (feature flag + token configured).
  Future<bool> isEnabled();

  /// Import transactions from the bank API into local storage.
  /// Returns the number of new transactions imported.
  Future<int> importTransactions({DateTime? from, DateTime? to});

  /// Get all imported transactions (local, from Drift or in-memory).
  Future<List<BankTransaction>> getTransactions();

  /// Get transactions filtered by category.
  Future<List<BankTransaction>> getTransactionsByCategory(String categoryId);

  /// Get spending summary by category for a date range.
  Future<List<CategorySummary>> getSpendingSummary({
    DateTime? from,
    DateTime? to,
  });

  /// Link a transaction to a PiggyVault deposit (mark as used).
  Future<void> linkToDeposit(String transactionId);

  /// Disconnect from the bank (revoke token, clear local data).
  Future<void> disconnect();
}

/// Summary of spending in a category.
class CategorySummary {
  final String categoryId;
  final String displayName;
  final String emoji;
  final int totalSpentCents;
  final int transactionCount;
  final bool isEssential;

  const CategorySummary({
    required this.categoryId,
    required this.displayName,
    required this.emoji,
    required this.totalSpentCents,
    required this.transactionCount,
    required this.isEssential,
  });

  double get totalSpentUah => totalSpentCents.abs() / 100;
}

/// Exception thrown by bank API calls.
class BankApiException implements Exception {
  final String message;
  final int? statusCode;
  final BankProvider? provider;

  const BankApiException(this.message, {this.statusCode, this.provider});

  @override
  String toString() =>
      'BankApiException: $message${statusCode != null ? ' ($statusCode)' : ''}';
}

/// Well-known secure storage keys for bank tokens.
class BankTokenKeys {
  static String forProvider(BankProvider p) => 'bank_token_${p.name}';

  const BankTokenKeys._();
}

/// Stub bank datasource for tests.
///
/// Returns canned transactions. No network calls.
class StubBankDataSource implements IBankDataSource {
  final List<BankTransaction> _transactions = [];
  bool _configured = true;

  @override
  BankProvider get provider => BankProvider.monobank;

  @override
  Future<bool> isConfigured() async => _configured;

  @override
  Future<List<BankTransaction>> fetchTransactions({
    required DateTime from,
    required DateTime to,
  }) async {
    return _transactions
        .where((t) =>
            !t.timestamp.isBefore(from) && !t.timestamp.isAfter(to))
        .toList();
  }

  @override
  Future<bool> testConnection() async => _configured;

  @override
  Future<void> disconnect() async {
    _configured = false;
    _transactions.clear();
  }

  /// Test helper: seed transactions.
  void seedTransactions(List<BankTransaction> txns) {
    _transactions.addAll(txns);
  }

  /// Test helper: set configured state.
  void setConfigured(bool value) => _configured = value;
}

/// Banking service implementation.
///
/// Orchestrates: datasource (API) → MCC categorizer → local storage.
/// Does NOT touch Drift directly — the caller (Riverpod provider)
/// handles persistence. This keeps the service testable.
class BankingService implements IBankingService {
  final IBankDataSource _datasource;
  final MccCategorizer _categorizer;

  /// In-memory transaction cache. In production, this would be
  /// backed by a Drift table `bank_transactions`. For now, the
  /// service stores them in memory for the session.
  final List<BankTransaction> _cache = [];

  BankingService({
    required IBankDataSource datasource,
    MccCategorizer? categorizer,
  })  : _datasource = datasource,
        _categorizer = categorizer ?? const MccCategorizer();

  @override
  Future<bool> isEnabled() async => _datasource.isConfigured();

  @override
  Future<int> importTransactions({DateTime? from, DateTime? to}) async {
    final now = DateTime.now();
    final fromDate = from ?? now.subtract(const Duration(days: 30));
    final toDate = to ?? now;

    final fetched = await _datasource.fetchTransactions(from: fromDate, to: toDate);

    // Auto-categorize each transaction via MCC.
    final categorized = fetched.map((t) {
      if (t.mcc == null) return t;
      final category = _categorizer.categorize(t.mcc);
      if (category == null) return t;
      return t.copyWith(category: category.id);
    }).toList();

    // Deduplicate by ID (in case of re-import).
    final existingIds = _cache.map((t) => t.id).toSet();
    final newTxns = categorized.where((t) => !existingIds.contains(t.id)).toList();

    _cache.addAll(newTxns);
    return newTxns.length;
  }

  @override
  Future<List<BankTransaction>> getTransactions() async {
    return List.unmodifiable(_cache);
  }

  @override
  Future<List<BankTransaction>> getTransactionsByCategory(String categoryId) async {
    return _cache.where((t) => t.category == categoryId).toList();
  }

  @override
  Future<List<CategorySummary>> getSpendingSummary({
    DateTime? from,
    DateTime? to,
  }) async {
    final filtered = _cache.where((t) {
      if (from != null && t.timestamp.isBefore(from)) return false;
      if (to != null && t.timestamp.isAfter(to)) return false;
      return true;
    }).toList();

    // Group by category.
    final byCategory = <String, List<BankTransaction>>{};
    for (final t in filtered) {
      final cat = t.category ?? 'other';
      byCategory.putIfAbsent(cat, () => []).add(t);
    }

    // Build summaries.
    final summaries = <CategorySummary>[];
    for (final entry in byCategory.entries) {
      final cat = entry.key == 'other'
          ? MccCategorizer.other
          : _categorizer.categorize(entry.value.firstWhere((t) => t.mcc != null).mcc) ??
              MccCategorizer.other;

      final total = entry.value.fold<int>(0, (s, t) => s + t.amountCents);
      summaries.add(CategorySummary(
        categoryId: cat.id,
        displayName: cat.displayName,
        emoji: cat.emoji,
        totalSpentCents: total,
        transactionCount: entry.value.length,
        isEssential: cat.isEssential,
      ));
    }

    // Sort by absolute amount descending.
    summaries.sort((a, b) => b.totalSpentCents.abs().compareTo(a.totalSpentCents.abs()));
    return summaries;
  }

  @override
  Future<void> linkToDeposit(String transactionId) async {
    final idx = _cache.indexWhere((t) => t.id == transactionId);
    if (idx != -1) {
      _cache[idx] = _cache[idx].copyWith(isLinkedToDeposit: true);
    }
  }

  @override
  Future<void> disconnect() async {
    await _datasource.disconnect();
    _cache.clear();
  }
}

/// Riverpod provider for banking service.
/// Default: stub. Override in main.dart with production datasource
/// when banking is enabled.
final bankingServiceProvider = Provider<IBankingService>((ref) {
  throw UnimplementedError(
      'bankingServiceProvider must be overridden. '
      'Use StubBankDataSource for tests, '
      'MonobankDataSource for production.');
});
