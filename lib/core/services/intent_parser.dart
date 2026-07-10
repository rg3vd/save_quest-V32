/// Batch 11 — Voice command intent parser.
///
/// Pure-Dart, regex-based parser for Ukrainian voice commands.
/// No external dependencies (no Claude API, no network calls).
/// Returns a typed [ParsedIntent] that the caller dispatches to the
/// appropriate UseCase (DepositService, PriceForecastService, etc.).
///
/// Supported commands (case-insensitive, Ukrainian):
///   "додай 500 на PS5"          → AddDepositIntent
///   "додай 500 грн на PS5"      → AddDepositIntent (currency suffix)
///   "прогноз ціни PS5"          → PriceForecastIntent
///   "яка ціна PS5"              → PriceForecastIntent (alias)
///   "покажи прогноз PS5"        → PriceForecastIntent (alias)
///   "скільки я накопичив"        → ReadSavingsIntent
///   "яка моя серія"             → ReadStreakIntent
///   "встанови ціль 25000 на PS5" → UpdateGoalTargetIntent
///   "додай ціну 18500 для PS5"  → AddPriceIntent
///   "додай ціну 18500 для PS5 розетка" → AddPriceIntent (with store)
///   "скасуй"                    → CancelIntent
///   "допомога"                  → HelpIntent
///
/// Unknown commands return [UnknownIntent] with the original text.
/// The caller can then fall back to text-based input or show an error.
library;

/// Base class for all parsed intents.
sealed class ParsedIntent {
  /// Original recognized text (for audit trail / UI display).
  final String rawText;

  const ParsedIntent({required this.rawText});
}

/// "додай 500 на PS5" / "додай 500 грн на PS5"
class AddDepositIntent extends ParsedIntent {
  /// Deposit amount in display units (UAH, not kopecks).
  /// Caller converts to kopecks via `displayToCents`.
  final double amount;

  /// Goal name or identifier as spoken. May be a partial match —
  /// caller resolves to actual goalId via fuzzy lookup.
  final String goalName;

  const AddDepositIntent({
    required this.amount,
    required this.goalName,
    required super.rawText,
  });
}

/// "прогноз ціни PS5" / "яка ціна PS5" / "покажи прогноз PS5"
class PriceForecastIntent extends ParsedIntent {
  final String goalName;

  const PriceForecastIntent({
    required this.goalName,
    required super.rawText,
  });
}

/// "скільки я накопичив" / "який мій баланс"
class ReadSavingsIntent extends ParsedIntent {
  const ReadSavingsIntent({required super.rawText});
}

/// "яка моя серія" / "який стрік"
class ReadStreakIntent extends ParsedIntent {
  const ReadStreakIntent({required super.rawText});
}

/// "встанови ціль 25000 на PS5" / "зміни ціль PS5 на 25000"
class UpdateGoalTargetIntent extends ParsedIntent {
  /// New target amount in display units (UAH).
  final double amount;
  final String goalName;

  const UpdateGoalTargetIntent({
    required this.amount,
    required this.goalName,
    required super.rawText,
  });
}

/// "додай ціну 18500 для PS5" / "додай ціну 18500 для PS5 розетка"
class AddPriceIntent extends ParsedIntent {
  /// Price in display units (UAH).
  final double price;
  final String goalName;

  /// Optional store name. If absent, caller prompts user or uses
  /// a default like "Невідомий магазин".
  final String? storeName;

  const AddPriceIntent({
    required this.price,
    required this.goalName,
    this.storeName,
    required super.rawText,
  });
}

/// "скасуй" / "стоп" / "відміна"
class CancelIntent extends ParsedIntent {
  const CancelIntent({required super.rawText});
}

/// "допомога" / "що ти вмієш" / "команди"
class HelpIntent extends ParsedIntent {
  const HelpIntent({required super.rawText});
}

/// Unrecognized command. Caller shows help or falls back to text input.
class UnknownIntent extends ParsedIntent {
  const UnknownIntent({required super.rawText});
}

/// Parses Ukrainian voice commands into typed [ParsedIntent] objects.
///
/// Pure function — no side effects, no I/O. Trivially testable.
class IntentParser {
  const IntentParser();

  /// Parse a recognized text command into a [ParsedIntent].
  ///
  /// Returns [UnknownIntent] if the command doesn't match any
  /// known pattern. The caller decides how to handle unknowns
  /// (show help, fall back to text input, etc.).
  ParsedIntent parse(String text) {
    final normalized = _normalize(text);
    if (normalized.isEmpty) {
      return UnknownIntent(rawText: text);
    }

    // Cancel / stop
    if (_cancelPattern.hasMatch(normalized)) {
      return CancelIntent(rawText: text);
    }

    // Help
    if (_helpPattern.hasMatch(normalized)) {
      return HelpIntent(rawText: text);
    }

    // Read savings
    if (_readSavingsPattern.hasMatch(normalized)) {
      return ReadSavingsIntent(rawText: text);
    }

    // Read streak
    if (_readStreakPattern.hasMatch(normalized)) {
      return ReadStreakIntent(rawText: text);
    }

    // Add price: "додай ціну 18500 для PS5 [розетка]"
    final addPriceMatch = _addPricePattern.firstMatch(normalized);
    if (addPriceMatch != null) {
      final price = double.tryParse(addPriceMatch.group(1)!) ?? 0;
      final goalName = addPriceMatch.group(2)!.trim();
      final storeName = addPriceMatch.group(3)?.trim();
      return AddPriceIntent(
        price: price,
        goalName: goalName,
        storeName: (storeName != null && storeName.isNotEmpty) ? storeName : null,
        rawText: text,
      );
    }

    // Update goal target: "встанови ціль 25000 на PS5"
    final updateTargetMatch = _updateTargetPattern.firstMatch(normalized);
    if (updateTargetMatch != null) {
      final amount = double.tryParse(updateTargetMatch.group(1)!) ?? 0;
      final goalName = updateTargetMatch.group(2)!.trim();
      return UpdateGoalTargetIntent(
        amount: amount,
        goalName: goalName,
        rawText: text,
      );
    }

    // Add deposit: "додай 500 на PS5" / "додай 500 грн на PS5"
    final addDepositMatch = _addDepositPattern.firstMatch(normalized);
    if (addDepositMatch != null) {
      final amountStr = addDepositMatch.group(1)!.replaceAll(',', '.');
      final amount = double.tryParse(amountStr) ?? 0;
      final goalName = addDepositMatch.group(2)!.trim();
      return AddDepositIntent(
        amount: amount,
        goalName: goalName,
        rawText: text,
      );
    }

    // Price forecast: "прогноз ціни PS5" / "яка ціна PS5"
    final forecastMatch = _forecastPattern.firstMatch(normalized);
    if (forecastMatch != null) {
      final goalName = forecastMatch.group(1)!.trim();
      return PriceForecastIntent(
        goalName: goalName,
        rawText: text,
      );
    }

    return UnknownIntent(rawText: text);
  }

  /// Lowercase, trim, collapse multiple spaces, replace common
  /// transcription artifacts from speech_to_text.
  String _normalize(String text) {
    return text
        .toLowerCase()
        .replaceAll('грн', '') // strip currency suffix
        .replaceAll('₴', '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  // ── Regex patterns ──────────────────────────────────────────────
  // All patterns operate on NORMALIZED text (lowercase, no "грн").

  // "скасуй" / "стоп" / "відміна" / "отмена"
  static final _cancelPattern = RegExp(
    r'^(скасуй|стоп|відміна|отмена|cancel|stop)$',
  );

  // "допомога" / "що ти вмієш" / "команди" / "help"
  static final _helpPattern = RegExp(
    r'^(допомога|що ти вмієш|команди|help|допоможи)$',
  );

  // "скільки я накопичив" / "який мій баланс" / "баланс"
  static final _readSavingsPattern = RegExp(
    r'^(скільки я накопичив|який мій баланс|баланс|скільки в мене|how much)',
  );

  // "яка моя серія" / "який стрік" / "серія"
  static final _readStreakPattern = RegExp(
    r'^(яка моя серія|який стрік|серія|streak)',
  );

  // "додай ціну 18500 для PS5 [розетка]"
  // Group 1: price, Group 2: goal name, Group 3: optional store
  static final _addPricePattern = RegExp(
    r'(?:додай|добав)\s+(?:ціну|цену)\s+(\d+(?:[.,]\d+)?)\s+(?:для|для|на)\s+(.+?)(?:\s+(\S+))?$',
  );

  // "встанови ціль 25000 на PS5" / "зміни ціль PS5 на 25000"
  static final _updateTargetPattern = RegExp(
    r'(?:встанови|зміни)\s+ціль\s+(\d+(?:[.,]\d+)?)\s+на\s+(.+)$',
  );

  // "додай 500 на PS5"
  // Group 1: amount (supports comma or dot decimals), Group 2: goal name
  static final _addDepositPattern = RegExp(
    r'(?:додай|добав)\s+(\d+(?:[.,]\d+)?)\s+на\s+(.+)$',
  );

  // "прогноз ціни PS5" / "яка ціна PS5" / "покажи прогноз PS5"
  static final _forecastPattern = RegExp(
    r'(?:прогноз ціни|яка ціна|покажи прогноз|прогноз ціни для|прогноз для)\s+(.+)$',
  );
}
