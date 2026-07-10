/// Batch 14 — MCC (Merchant Category Code) categorizer.
///
/// Pure function: maps 4-digit MCC codes to human-readable spending
/// categories. Based on ISO 18245 standard + common Ukrainian merchant
/// categories.
///
/// Used by [BankingService] to auto-categorize imported transactions
/// WITHOUT calling any AI API. 100% local.
library;

/// Spending category derived from MCC code.
class SpendingCategory {
  /// Machine-readable ID (e.g. 'groceries', 'transport', 'entertainment').
  final String id;

  /// Ukrainian display name.
  final String displayName;

  /// Emoji for UI.
  final String emoji;

  /// Whether this category is "essential" (needs) vs "discretionary" (wants).
  /// Used by AI Coach to suggest savings opportunities.
  final bool isEssential;

  const SpendingCategory({
    required this.id,
    required this.displayName,
    required this.emoji,
    required this.isEssential,
  });
}

/// Pure-function MCC categorizer.
class MccCategorizer {
  const MccCategorizer();

  /// Categorize a 4-digit MCC code.
  /// Returns null for unknown codes (caller can use 'other').
  SpendingCategory? categorize(int? mcc) {
    if (mcc == null) return null;

    // Groceries / supermarkets
    if (_inRange(mcc, 5411, 5499) || mcc == 5411) {
      return const SpendingCategory(
          id: 'groceries', displayName: 'Продукти', emoji: '🛒', isEssential: true);
    }

    // Restaurants / fast food
    if (_inRange(mcc, 5811, 5814) || _inRange(mcc, 5812, 5813)) {
      return const SpendingCategory(
          id: 'dining', displayName: 'Кафе та ресторани', emoji: '🍽️', isEssential: false);
    }

    // Transport: fuel, taxi, airlines, trains
    if (_inRange(mcc, 4111, 4131) || _inRange(mcc, 4400, 4500) ||
        _inRange(mcc, 5541, 5542) || _inRange(mcc, 4900, 4900)) {
      return const SpendingCategory(
          id: 'transport', displayName: 'Транспорт', emoji: '🚗', isEssential: true);
    }

    // Entertainment: movies, games, sports
    if (_inRange(mcc, 7832, 7833) || _inRange(mcc, 7991, 7999) ||
        _inRange(mcc, 5941, 5947) || _inRange(mcc, 5735, 5735)) {
      return const SpendingCategory(
          id: 'entertainment', displayName: 'Розваги', emoji: '🎮', isEssential: false);
    }

    // Electronics / computers
    if (_inRange(mcc, 5732, 5734) || mcc == 5045) {
      return const SpendingCategory(
          id: 'electronics', displayName: 'Електроніка', emoji: '💻', isEssential: false);
    }

    // Clothing
    if (_inRange(mcc, 5651, 5661) || _inRange(mcc, 5691, 5699)) {
      return const SpendingCategory(
          id: 'clothing', displayName: 'Одяг', emoji: '👕', isEssential: false);
    }

    // Health / pharmacy
    if (_inRange(mcc, 5912, 5912) || _inRange(mcc, 8011, 8099)) {
      return const SpendingCategory(
          id: 'health', displayName: 'Здоров\'я', emoji: '💊', isEssential: true);
    }

    // Utilities / telecom
    if (_inRange(mcc, 4900, 4900) || _inRange(mcc, 4814, 4815) ||
        _inRange(mcc, 4899, 4899)) {
      return const SpendingCategory(
          id: 'utilities', displayName: 'Комуналка та зв\'язок', emoji: '📱', isEssential: true);
    }

    // Education
    if (_inRange(mcc, 8211, 8299) || _inRange(mcc, 8351, 8351)) {
      return const SpendingCategory(
          id: 'education', displayName: 'Освіта', emoji: '📚', isEssential: true);
    }

    // Home / furniture
    if (_inRange(mcc, 5200, 5399) || _inRange(mcc, 5712, 5719)) {
      return const SpendingCategory(
          id: 'home', displayName: 'Дім та меблі', emoji: '🏠', isEssential: true);
    }

    // Travel / hotels
    if (_inRange(mcc, 3501, 3836) || _inRange(mcc, 7011, 7012)) {
      return const SpendingCategory(
          id: 'travel', displayName: 'Подорожі', emoji: '✈️', isEssential: false);
    }

    // Cash withdrawal / ATM
    if (mcc == 6011 || _inRange(mcc, 6010, 6011)) {
      return const SpendingCategory(
          id: 'cash', displayName: 'Зняття готівки', emoji: '💵', isEssential: true);
    }

    // Income / salary / transfer (positive amounts)
    if (mcc == 6536 || mcc == 4828) {
      return const SpendingCategory(
          id: 'income', displayName: 'Надходження', emoji: '💰', isEssential: true);
    }

    return null;
  }

  /// Fallback category for unknown MCC codes.
  static const SpendingCategory other = SpendingCategory(
      id: 'other', displayName: 'Інше', emoji: '📦', isEssential: false);

  bool _inRange(int value, int start, int end) =>
      value >= start && value <= end;
}
