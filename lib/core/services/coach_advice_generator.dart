/// Batch 13 — Coach Advice Generator (F30).
///
/// Generates personalized savings advice based on [SpendingPattern].
/// 100% local — no OpenRouter calls, no network. Uses heuristics
/// and rules to produce Ukrainian-language advice with cyberpunk style.
///
/// The advice falls back to OpenRouter ONLY for complex user-initiated
/// queries (handled by the existing [OpenRouterService]). This class
/// handles the automated "Порада дня" on the dashboard.
library;

import 'pattern_analyzer_service.dart';

/// A single piece of coach advice.
class CoachAdvice {
  /// Short headline (1-5 words).
  final String title;

  /// Body text (1-2 sentences, Ukrainian).
  final String body;

  /// Priority level for styling.
  final AdvicePriority priority;

  /// Cyberpunk emoji for visual flair.
  final String emoji;

  const CoachAdvice({
    required this.title,
    required this.body,
    required this.priority,
    required this.emoji,
  });
}

/// Priority determines the card color in the UI.
enum AdvicePriority {
  /// Positive: green accent. Streak maintained, goal reached, etc.
  success,

  /// Neutral: blue accent. Informational tips.
  info,

  /// Warning: amber accent. Streak at risk, missed deposits.
  warning,

  /// Urgent: red accent. Long inactivity, broken streak.
  urgent,
}

/// Pure-function advice generator. No I/O.
class CoachAdviceGenerator {
  const CoachAdviceGenerator();

  /// Generate a single "Порада дня" based on the spending pattern.
  CoachAdvice generate(SpendingPattern pattern) {
    // Priority 1: Urgent — long inactivity (7+ days).
    if (pattern.daysSinceLastDeposit >= 7 && pattern.totalDeposits > 0) {
      return CoachAdvice(
        title: 'Серія під загрозою!',
        body: 'Ви не робили внесок вже ${pattern.daysSinceLastDeposit} днів. '
            'Серія може обірватися! Зробіть хоча б невеликий внесок прямо зараз.',
        priority: AdvicePriority.urgent,
        emoji: '⚠️',
      );
    }

    // Priority 2: Urgent — no deposits at all.
    if (pattern.totalDeposits == 0) {
      return const CoachAdvice(
        title: 'Перший крок',
        body: 'Ви ще не зробили жодного внеску. Почніть з будь-якої суми — '
            'навіть 50₴ запускає вашу серію та відкриває досягнення!',
        priority: AdvicePriority.urgent,
        emoji: '🎯',
      );
    }

    // Priority 3: Warning — streak breaking (3-6 days since last).
    if (pattern.daysSinceLastDeposit >= 3 && pattern.daysSinceLastDeposit < 7) {
      return CoachAdvice(
        title: 'Не втрачайте темп!',
        body: 'Минуло ${pattern.daysSinceLastDeposit} дні з останнього внеску. '
            'Серія ще активна, але ризикує обірватися. Зробіть внесок сьогодні!',
        priority: AdvicePriority.warning,
        emoji: '⚡',
      );
    }

    // Priority 4: Success — high streak.
    if (pattern.currentStreak >= 30) {
      return CoachAdvice(
        title: 'Безсмертний вогонь! 🪐',
        body: 'Ваша серія ${pattern.currentStreak} днів — це легендарний рівень! '
            'Множник XP x1.5 активний. Продовжуйте в тому ж дусі!',
        priority: AdvicePriority.success,
        emoji: '🪐',
      );
    }

    // Priority 5: Success — deposits increasing.
    if (pattern.depositsIncreasing) {
      return CoachAdvice(
        title: 'Зростаюча сила!',
        body: 'Ваші внески збільшуються з часом — вітаємо! Середній внесок: '
            '${(pattern.avgDepositCents / 100).toStringAsFixed(0)}₴. '
            'Спробуйте збільшити ціль на 10%.',
        priority: AdvicePriority.success,
        emoji: '📈',
      );
    }

    // Priority 6: Success — high consistency.
    if (pattern.consistencyScore >= 70) {
      return CoachAdvice(
        title: 'Залізна дисципліна!',
        body: 'Ваша регулярність ${pattern.consistencyScore}/100 — '
            'вражаючий результат! Ви робите внески кожні '
            '${pattern.avgDaysBetweenDeposits.toStringAsFixed(0)} дн. '
            'Так тримати!',
        priority: AdvicePriority.success,
        emoji: '🔩',
      );
    }

    // Priority 7: Info — new saver with first deposits.
    if (pattern.isNewSaver) {
      return CoachAdvice(
        title: 'Перші кроки',
        body: 'Ви зробили ${pattern.totalDeposits} внесків. '
            'Накопичено ${(pattern.totalSavedCents / 100).toStringAsFixed(0)}₴. '
            'Робіть внески щодня для розгонки серії!',
        priority: AdvicePriority.info,
        emoji: '🌱',
      );
    }

    // Priority 8: Info — moderate consistency, room for improvement.
    if (pattern.consistencyScore >= 40) {
      return CoachAdvice(
        title: 'Непогано, але є куди зростати',
        body: 'Ваш показник регулярності ${pattern.consistencyScore}/100. '
            'Спробуйте робити внески частіше — навіть маленькі суми '
            'підтримують серію.',
        priority: AdvicePriority.info,
        emoji: '💡',
      );
    }

    // Priority 9: Warning — low consistency.
    if (pattern.consistencyScore < 40 && pattern.totalDeposits >= 3) {
      return CoachAdvice(
        title: 'Час взяти під контроль',
        body: 'Ваша регулярність ${pattern.consistencyScore}/100 — '
            'низька. Спробуйте встановити правило Auto-Save: '
            'фіксований внесок щотижня.',
        priority: AdvicePriority.warning,
        emoji: '🔧',
      );
    }

    // Default: neutral encouragement.
    return CoachAdvice(
      title: 'Прогрес — найкраща мотивація',
      body: 'Всього внесків: ${pattern.totalDeposits}. '
          'Накопичено: ${(pattern.totalSavedCents / 100).toStringAsFixed(0)}₴. '
          'Кожен внесок наближає вас до цілі!',
      priority: AdvicePriority.info,
      emoji: '🚀',
    );
  }

  /// Generate multiple tips (for a "tips" carousel).
  /// Returns up to 3 distinct pieces of advice.
  List<CoachAdvice> generateTips(SpendingPattern pattern) {
    final tips = <CoachAdvice>[];

    // Always include the primary advice.
    tips.add(generate(pattern));

    // Add consistency tip if not already mentioned.
    if (pattern.consistencyScore < 70 && pattern.totalDeposits >= 3) {
      tips.add(CoachAdvice(
        title: 'Регулярність — ключ',
        body: 'Маленькі, але часті внески ефективніше за великі та рідкі. '
            'Спробуйте 50₴ щодня замість 350₴ раз на тиждень.',
        priority: AdvicePriority.info,
        emoji: '🔑',
      ));
    }

    // Add streak tip.
    if (pattern.currentStreak < 7 && pattern.totalDeposits > 0) {
      tips.add(CoachAdvice(
        title: 'Серія 7 днів = множник x1.2',
        body: 'Досягніть 7-денної серії для бонусного множника XP. '
            'Залишилось ${7 - pattern.currentStreak} днів!',
        priority: AdvicePriority.info,
        emoji: '🔥',
      ));
    }

    return tips.take(3).toList();
  }
}
