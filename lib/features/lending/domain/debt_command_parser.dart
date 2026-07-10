/// F25 — Voice Debt Secretary: Debt Command Parser.
///
/// Pure-Dart NLP parser for Ukrainian debt-creation commands.
/// Extracts: debtor name, amount (+ currency), due date, note.
///
/// Supported patterns (case-insensitive):
///   "Запиши борг Максиму 500 гривень завтра"
///   "Він винен мені 1000$ до кінця місяця"
///   "Борг Олені 250 євро через 3 дні на каву"
///   "Сергій повинен 800 грн 15 серпня"
///   "Запиши борг Сергію 800"  (no currency → uses default)
///
/// Ukrainian NLP challenges handled:
///   - Name inflection: "Максиму" / "Максима" / "Максим" → "Максим"
///     (best-effort de-inflection via common suffix stripping)
///   - Currency: грн, ₴, $, долар, євро, euro
///   - Relative dates: "завтра", "післязавтра", "через N днів/тижнів"
///   - Absolute dates: "15 серпня", "15.08", "15/08/2026"
///   - "до кінця місяця" → end of current month
///
/// NO external dependencies (no Claude, no API). 100% local regex.
library;

/// Parsed debt command.
class DebtCommandEntity {
  /// Debtor name (de-inflected to nominative case, best-effort).
  final String debtorName;

  /// Amount in kopecks (minor units, converted to UAH equivalent).
  final int amountCents;

  /// Currency code: 'UAH', 'USD', 'EUR'.
  final String currency;

  /// Due date (null if not specified — caller defaults to +7 days).
  final DateTime? dueDate;

  /// Whether dueDate was explicitly specified by the user.
  final bool hasExplicitDate;

  /// Optional note (e.g. "на каву", "за ремонт").
  final String? note;

  /// Original raw text (for audit trail / UI display).
  final String rawText;

  const DebtCommandEntity({
    required this.debtorName,
    required this.amountCents,
    required this.currency,
    required this.dueDate,
    required this.hasExplicitDate,
    this.note,
    required this.rawText,
  });
}

/// Result of parsing — either success with entity or failure with reason.
class DebtParseResult {
  final DebtCommandEntity? entity;
  final String? error;

  const DebtParseResult.success(this.entity) : error = null;
  const DebtParseResult.failure(this.error) : entity = null;

  bool get isSuccess => entity != null;
}

/// Pure-function debt command parser.
class DebtCommandParser {
  const DebtCommandParser();

  /// Parse a voice/text command into a [DebtCommandEntity].
  DebtParseResult parse(String input, {DateTime? now}) {
    final currentTime = now ?? DateTime.now();
    final normalized = _normalize(input);

    if (normalized.isEmpty) {
      return const DebtParseResult.failure('Порожній текст команди');
    }

    // Extract amount + currency.
    final amountMatch = _amountPattern.firstMatch(normalized);
    if (amountMatch == null) {
      return const DebtParseResult.failure('Не вдалося знайти суму боргу');
    }

    final amountStr = amountMatch.group(1)!.replaceAll(',', '.');
    final amount = double.tryParse(amountStr);
    if (amount == null || amount <= 0) {
      return const DebtParseResult.failure('Невірна сума боргу');
    }

    final currencyStr = amountMatch.group(2)?.trim().toLowerCase() ?? '';
    final currency = _parseCurrency(currencyStr);
    final amountCents = _toCents(amount, currency);

    // Extract debtor name.
    final nameMatch = _namePattern.firstMatch(normalized);
    // Fallback: "NAME повинен/винен NUMBER" (subject before verb)
    final nameMatchSubject = nameMatch == null
        ? _namePatternSubject.firstMatch(normalized)
        : null;
    if (nameMatch == null && nameMatchSubject == null) {
      return const DebtParseResult.failure('Не вдалося знайти ім\'я боржника');
    }

    final rawName = (nameMatch?.group(1) ?? nameMatchSubject?.group(1))!.trim();
    final debtorName = _deInflectName(rawName);

    if (debtorName.isEmpty) {
      return const DebtParseResult.failure('Ім\'я боржника порожнє');
    }

    // Extract due date.
    final dateResult = _parseDate(normalized, currentTime);

    // Extract note.
    final note = _extractNote(normalized);

    return DebtParseResult.success(DebtCommandEntity(
      debtorName: debtorName,
      amountCents: amountCents,
      currency: currency,
      dueDate: dateResult.date,
      hasExplicitDate: dateResult.found,
      note: note,
      rawText: input,
    ));
  }

  String _normalize(String text) {
    return text
        .toLowerCase()
        .trim()
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll('₴', ' грн ');
  }

  String _parseCurrency(String? str) {
    if (str == null || str.isEmpty) return 'UAH';
    if (str.contains('\$') || str.contains('долар')) return 'USD';
    if (str.contains('євро') || str.contains('euro') || str.contains('€')) return 'EUR';
    return 'UAH';
  }

  int _toCents(double amount, String currency) {
    switch (currency) {
      case 'USD':
        return (amount * 40 * 100).round();
      case 'EUR':
        return (amount * 43 * 100).round();
      default:
        return (amount * 100).round();
    }
  }

  String _deInflectName(String name) {
    if (name.length < 3) return name;
    String result = name;

    // Male dative: -у → remove ("Максиму" → "Максим")
    if (result.endsWith('у') && result.length > 3) {
      result = result.substring(0, result.length - 1);
    }
    // Male dative: -ю → -й ("Андрію" → "Андрій")
    else if (result.endsWith('ю') && result.length > 3) {
      result = '${result.substring(0, result.length - 1)}й';
    }
    // Male genitive: -а → remove ("Максима" → "Максим")
    // Keep female names ending in -а (Олена)
    else if (result.endsWith('а') && result.length > 4) {
      final beforeA = result[result.length - 2];
      if (_isConsonant(beforeA)) {
        result = result.substring(0, result.length - 1);
      }
    }
    // Female dative: -і → -а ("Олені" → "Олена")
    else if (result.endsWith('і') && result.length > 4) {
      final beforeI = result[result.length - 2];
      if (_isVowel(beforeI) || beforeI == 'н' || beforeI == 'р') {
        result = '${result.substring(0, result.length - 1)}а';
      }
    }

    if (result.isNotEmpty) {
      result = result[0].toUpperCase() + result.substring(1);
    }
    return result;
  }

  bool _isConsonant(String ch) =>
      'бвгджзйклмнпрстфхцчшщ'.contains(ch);
  bool _isVowel(String ch) =>
      'аеєиіїоуьюя'.contains(ch);

  _DateParseResult _parseDate(String text, DateTime now) {
    if (text.contains('завтра') && !text.contains('після')) {
      return _DateParseResult(
          date: _dateOnly(now.add(const Duration(days: 1))), found: true);
    }
    if (text.contains('післязавтра') || text.contains('після завтра')) {
      return _DateParseResult(
          date: _dateOnly(now.add(const Duration(days: 2))), found: true);
    }
    final throughDays =
        RegExp(r'через\s+(\d+)\s+(?:днів|дня|день|доби|дні)').firstMatch(text);
    if (throughDays != null) {
      final days = int.parse(throughDays.group(1)!);
      return _DateParseResult(
          date: _dateOnly(now.add(Duration(days: days))), found: true);
    }
    final throughWeeks =
        RegExp(r'через\s+(\d+)\s+(?:тижнів|тиждень|тижні)').firstMatch(text);
    if (throughWeeks != null) {
      final weeks = int.parse(throughWeeks.group(1)!);
      return _DateParseResult(
          date: _dateOnly(now.add(Duration(days: weeks * 7))), found: true);
    }
    if (text.contains('кінц')) {
      return _DateParseResult(
          date: DateTime(now.year, now.month + 1, 0, 23, 59), found: true);
    }

    // Month name + day: "15 серпня"
    final monthInfo = _findMonthName(text);
    if (monthInfo != null) {
      final dayMatch =
          RegExp(r'(\d{1,2})\s+' + monthInfo.monthUa).firstMatch(text);
      if (dayMatch != null) {
        final day = int.parse(dayMatch.group(1)!);
        var year = now.year;
        if (monthInfo.month < now.month) year++;
        return _DateParseResult(
            date: DateTime(year, monthInfo.month, day), found: true);
      }
    }

    // Numeric: "15.08" / "15/08" / "15.08.2026"
    final numericDate =
        RegExp(r'(\d{1,2})[./](\d{1,2})(?:[./](\d{4}))?').firstMatch(text);
    if (numericDate != null) {
      final day = int.parse(numericDate.group(1)!);
      final month = int.parse(numericDate.group(2)!);
      final yearStr = numericDate.group(3);
      final year = yearStr != null ? int.parse(yearStr) : now.year;
      return _DateParseResult(
          date: DateTime(year, month, day), found: true);
    }

    return _DateParseResult(date: null, found: false);
  }

  /// Strips time component from a DateTime, returning midnight (00:00:00).
  DateTime _dateOnly(DateTime dt) =>
      DateTime(dt.year, dt.month, dt.day);

  _MonthInfo? _findMonthName(String text) {
    const months = [
      ('січня', 1), ('лютого', 2), ('березня', 3), ('квітня', 4),
      ('травня', 5), ('червня', 6), ('липня', 7), ('серпня', 8),
      ('вересня', 9), ('жовтня', 10), ('листопада', 11), ('грудня', 12),
    ];
    for (final (genitive, monthNum) in months) {
      if (text.contains(genitive)) {
        return _MonthInfo(month: monthNum, monthUa: genitive);
      }
    }
    return null;
  }

  String? _extractNote(String text) {
    // "на каву", "за ремонт"
    final noteMatch =
        RegExp(r'\sна\s+([а-яієїґa-z\s]{3,})$').firstMatch(text);
    if (noteMatch != null) {
      final note = noteMatch.group(1)!.trim();
      if (!note.contains('завтра') && !note.contains('дн') &&
          !note.contains('тижн') && !note.contains('місяц')) {
        return note;
      }
    }
    final reasonMatch =
        RegExp(r'\sза\s+([а-яієїґa-z\s]{3,})$').firstMatch(text);
    if (reasonMatch != null) {
      return reasonMatch.group(1)!.trim();
    }
    return null;
  }

  static final _amountPattern = RegExp(
    r'(\d+(?:[.,]\d+)?)\s*(грн|₴|\$|долар(?:ів)?|євро|euro|€)?',
  );

  static final _namePattern = RegExp(
    r'(?:борг|повинен|винен)\s+([а-яієїґ]{1,}(?:\s+[а-яієїґ]{1,})?)\s+\d',
  );

  /// Fallback: "NAME повинен/винен NUMBER" — name comes before the verb.
  static final _namePatternSubject = RegExp(
    r'([а-яієїґ]{2,})\s+(?:повинен|винен)\s+\d',
  );
}

class _DateParseResult {
  final DateTime? date;
  final bool found;
  const _DateParseResult({required this.date, required this.found});
}

class _MonthInfo {
  final int month;
  final String monthUa;
  const _MonthInfo({required this.month, required this.monthUa});
}
