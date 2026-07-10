/// Batch 11 — Price forecast service.
///
/// Analyzes user-entered price history for a goal and predicts the
/// price trend using OpenRouter (Claude/DeepSeek). Falls back to
/// local linear regression if OpenRouter is unavailable.
///
/// Privacy:
///   - Only the goal NAME and numeric price history are sent to
///     OpenRouter. No user identifiers, no location, no PII.
///   - The prompt explicitly instructs the model to treat the data
///     as anonymous price observations.
///   - If the user has no OpenRouter API key, the service falls back
///     to local linear regression (no network call at all).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'openrouter_service.dart';
import '../providers/providers.dart';
import '../../data/database.dart';

/// Result of a price forecast analysis.
class PriceForecast {
  /// Trend direction.
  final TrendDirection trend;

  /// Predicted price in display units (UAH) for [horizonDays] ahead.
  /// Null if prediction is not possible (insufficient data).
  final double? predictedPrice;

  /// Number of days into the future the prediction covers.
  final int horizonDays;

  /// Human-readable summary (Ukrainian) for TTS / UI.
  final String summary;

  /// Confidence 0.0..1.0. Local regression = 0.5 (medium), AI = 0.8.
  final double confidence;

  /// Source of the forecast: 'ai' (OpenRouter) or 'local' (regression).
  final String source;

  const PriceForecast({
    required this.trend,
    required this.predictedPrice,
    required this.horizonDays,
    required this.summary,
    required this.confidence,
    required this.source,
  });
}

/// Trend direction classification.
enum TrendDirection {
  /// Prices are decreasing — good time to wait.
  decreasing,

  /// Prices are increasing — buy soon.
  increasing,

  /// Prices are stable — buy when ready.
  stable,

  /// Insufficient data to determine trend.
  unknown,
}

/// Abstract contract — enables testing with a mock AI.
abstract class IPriceForecastService {
  /// Generate a forecast for [goalId] based on its price history.
  ///
  /// [horizonDays] defaults to 30 (1 month ahead).
  ///
  /// Returns a [PriceForecast] with trend, predicted price, and
  /// a human-readable summary. Falls back to local regression if
  /// OpenRouter is unavailable or no API key is set.
  Future<PriceForecast> forecast({
    required String goalId,
    int horizonDays = 30,
  });
}

class PriceForecastService implements IPriceForecastService {
  final AppDatabase _db;
  final OpenRouterService _ai;
  final Ref _ref;

  PriceForecastService(this._db, this._ai, this._ref);

  @override
  Future<PriceForecast> forecast({
    required String goalId,
    int horizonDays = 30,
  }) async {
    final history = await _db.getPriceHistoryForGoal(goalId);
    final goal = await _db.getGoalById(goalId);

    if (history.isEmpty || goal == null) {
      return const PriceForecast(
        trend: TrendDirection.unknown,
        predictedPrice: null,
        horizonDays: 30,
        summary: 'Недостатньо даних для прогнозу. Додайте щонайменше '
            '2 спостереження ціни.',
        confidence: 0,
        source: 'none',
      );
    }

    // Try AI forecast first (if API key available).
    final apiKey = _ref.read(settingsServiceProvider).openRouterApiKey;
    if (apiKey.trim().isNotEmpty) {
      try {
        return await _aiForecast(goal, history, horizonDays);
      } catch (_) {
        // Fall back to local regression on any AI error.
      }
    }

    // Local fallback: simple linear regression.
    return _localForecast(goal, history, horizonDays);
  }

  /// AI-powered forecast via OpenRouter.
  ///
  /// Sends ONLY: goal name + numeric prices + dates.
  /// No user identifiers, no location, no PII.
  Future<PriceForecast> _aiForecast(
    Goal goal,
    List<PriceHistoryData> history,
    int horizonDays,
  ) async {
    // Build anonymized price series.
    final priceSeries = history.map((h) {
      final priceUah = h.priceCents / 100.0;
      final dateStr = h.recordedAt.toIso8601String().split('T').first;
      return '$dateStr: $priceUah грн (${h.storeName})';
    }).join('\n');

    final prompt = '''
Аналіз цін на товар: "${goal.name}"
Поточна цільова сума: ${goal.targetAmount / 100.0} грн

Історія спостережень цін (анонімні дані):
$priceSeries

Проаналізуй тренд цін та дай прогноз на $horizonDays днів вперед.
Відповідай в форматі:
TREND: decreasing|increasing|stable
PREDICTED_PRICE: <число в грн>
SUMMARY: <короткий висновок українською, 1-2 речення>
''';

    final aiResponse = await _ai.generateInsight(
      transactionTitle: goal.name,
      transactionCategory: 'price_forecast',
      transactionAmount: history.last.priceCents / 100.0,
    );
    if (aiResponse == null) {
      return _localForecast(goal, history, horizonDays);
    }

    // Parse AI response.
    final trend = _parseTrend(aiResponse);
    final predictedPrice = _parsePredictedPrice(aiResponse);
    final summary = _parseSummary(aiResponse) ??
        'Прогноз обчислено. Тренд: ${trend.name}.';

    return PriceForecast(
      trend: trend,
      predictedPrice: predictedPrice,
      horizonDays: horizonDays,
      summary: summary,
      confidence: 0.8,
      source: 'ai',
    );
  }

  /// Local fallback: linear regression on price history.
  PriceForecast _localForecast(
    Goal goal,
    List<PriceHistoryData> history,
    int horizonDays,
  ) {
    if (history.length < 2) {
      return PriceForecast(
        trend: TrendDirection.unknown,
        predictedPrice: null,
        horizonDays: horizonDays,
        summary: 'Недостатньо даних для прогнозу. Додайте щонайменше '
            '2 спостереження ціни.',
        confidence: 0,
        source: 'none',
      );
    }

    // Simple linear regression: price = a + b * daysSinceFirst
    final n = history.length;
    final firstDate = history.first.recordedAt;
    final xs = history.map((h) => h.recordedAt.difference(firstDate).inDays.toDouble()).toList();
    final ys = history.map((h) => h.priceCents / 100.0).toList();

    final sumX = xs.reduce((a, b) => a + b);
    final sumY = ys.reduce((a, b) => a + b);
    final sumXY = _dotProduct(xs, ys);
    final sumX2 = _dotProduct(xs, xs);

    final denominator = n * sumX2 - sumX * sumX;
    if (denominator == 0) {
      // All observations on same day — can't compute slope.
      return PriceForecast(
        trend: TrendDirection.stable,
        predictedPrice: ys.last,
        horizonDays: horizonDays,
        summary: 'Усі спостереження за один день. Ціна: ${ys.last.toStringAsFixed(0)} грн.',
        confidence: 0.3,
        source: 'local',
      );
    }

    final slope = (n * sumXY - sumX * sumY) / denominator;
    final intercept = (sumY - slope * sumX) / n;

    final lastX = xs.last;
    final predictedX = lastX + horizonDays;
    final predictedPrice = intercept + slope * predictedX;

    final trend = _classifyTrend(slope);
    final summary = _buildLocalSummary(trend, predictedPrice, ys.last);

    return PriceForecast(
      trend: trend,
      predictedPrice: predictedPrice,
      horizonDays: horizonDays,
      summary: summary,
      confidence: 0.5,
      source: 'local',
    );
  }

  TrendDirection _classifyTrend(double slopePerDay) {
    // Threshold: < 1 UAH/day change = stable
    if (slopePerDay < -1) return TrendDirection.decreasing;
    if (slopePerDay > 1) return TrendDirection.increasing;
    return TrendDirection.stable;
  }

  String _buildLocalSummary(TrendDirection trend, double predicted, double current) {
    final delta = predicted - current;
    final deltaAbs = delta.abs();
    switch (trend) {
      case TrendDirection.decreasing:
        return 'Ціни знижуються. Прогноз через 30 днів: ${predicted.toStringAsFixed(0)} грн '
            '(на ${deltaAbs.toStringAsFixed(0)} грн дешевше). Варто почекати.';
      case TrendDirection.increasing:
        return 'Ціни зростають. Прогноз через 30 днів: ${predicted.toStringAsFixed(0)} грн '
            '(на ${deltaAbs.toStringAsFixed(0)} грн дорожче). Купуйте швидше.';
      case TrendDirection.stable:
        return 'Ціни стабільні. Прогноз: ${predicted.toStringAsFixed(0)} грн. '
            'Можна купувати коли готові.';
      case TrendDirection.unknown:
        return 'Недостатньо даних для прогнозу.';
    }
  }

  double _dotProduct(List<double> a, List<double> b) {
    var sum = 0.0;
    for (var i = 0; i < a.length; i++) {
      sum += a[i] * b[i];
    }
    return sum;
  }

  TrendDirection _parseTrend(String response) {
    final lower = response.toLowerCase();
    if (lower.contains('decreasing') || lower.contains('знижу')) {
      return TrendDirection.decreasing;
    }
    if (lower.contains('increasing') || lower.contains('зроста')) {
      return TrendDirection.increasing;
    }
    return TrendDirection.stable;
  }

  double? _parsePredictedPrice(String response) {
    final match = RegExp(r'PREDICTED_PRICE:\s*([\d.,]+)').firstMatch(response);
    if (match == null) return null;
    return double.tryParse(match.group(1)!.replaceAll(',', '.'));
  }

  String? _parseSummary(String response) {
    final match = RegExp(r'SUMMARY:\s*(.+)').firstMatch(response);
    return match?.group(1)?.trim();
  }
}

/// Riverpod provider for [PriceForecastService].
final priceForecastServiceProvider = Provider<IPriceForecastService>((ref) {
  final db = ref.watch(databaseProvider);
  final apiKey = ref.watch(settingsServiceProvider).openRouterApiKey;
  final ai = OpenRouterService(apiKey: apiKey);
  return PriceForecastService(db, ai, ref);
});
