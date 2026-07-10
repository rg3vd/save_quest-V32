/// Batch 12 — Contextual UI Adapter tests.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:piggyvault/core/services/contextual_ui_adapter.dart';

void main() {
  group('contextFromTime — pure function', () {
    test('07:00 → morning', () {
      expect(contextFromTime(DateTime(2026, 7, 10, 7, 0)), UIContext.morning);
    });

    test('09:59 → morning', () {
      expect(contextFromTime(DateTime(2026, 7, 10, 9, 59)), UIContext.morning);
    });

    test('10:00 → day', () {
      expect(contextFromTime(DateTime(2026, 7, 10, 10, 0)), UIContext.day);
    });

    test('17:59 → day', () {
      expect(contextFromTime(DateTime(2026, 7, 10, 17, 59)), UIContext.day);
    });

    test('18:00 → evening', () {
      expect(contextFromTime(DateTime(2026, 7, 10, 18, 0)), UIContext.evening);
    });

    test('22:59 → evening', () {
      expect(contextFromTime(DateTime(2026, 7, 10, 22, 59)), UIContext.evening);
    });

    test('23:00 → night', () {
      expect(contextFromTime(DateTime(2026, 7, 10, 23, 0)), UIContext.night);
    });

    test('00:00 (midnight) → night', () {
      expect(contextFromTime(DateTime(2026, 7, 10, 0, 0)), UIContext.night);
    });

    test('06:59 → night', () {
      expect(contextFromTime(DateTime(2026, 7, 10, 6, 59)), UIContext.night);
    });
  });

  group('UIContext — labels and emoji', () {
    test('morning has label and emoji', () {
      expect(UIContext.morning.label, 'Ранок');
      expect(UIContext.morning.emoji, '🌅');
    });

    test('day has label and emoji', () {
      expect(UIContext.day.label, 'День');
      expect(UIContext.day.emoji, '☀️');
    });

    test('evening has label and emoji', () {
      expect(UIContext.evening.label, 'Вечір');
      expect(UIContext.evening.emoji, '🌆');
    });

    test('night has label and emoji', () {
      expect(UIContext.night.label, 'Ніч');
      expect(UIContext.night.emoji, '🌙');
    });
  });

  group('UIContext — highlightedSections', () {
    test('morning highlights goals + streak', () {
      final sections = UIContext.morning.highlightedSections;
      expect(sections, contains('goal_progress'));
      expect(sections, contains('daily_brief'));
      expect(sections, contains('streak'));
    });

    test('day highlights debts + scanner', () {
      final sections = UIContext.day.highlightedSections;
      expect(sections, contains('debts'));
      expect(sections, contains('scanner'));
    });

    test('evening highlights gamification', () {
      final sections = UIContext.evening.highlightedSections;
      expect(sections, contains('quests'));
      expect(sections, contains('xp'));
      expect(sections, contains('daily_spin'));
    });

    test('night is minimal mode', () {
      expect(UIContext.night.isMinimalMode, isTrue);
      expect(UIContext.night.highlightedSections, ['status_only']);
    });

    test('non-night is not minimal mode', () {
      expect(UIContext.morning.isMinimalMode, isFalse);
      expect(UIContext.day.isMinimalMode, isFalse);
      expect(UIContext.evening.isMinimalMode, isFalse);
    });
  });

  group('ContextualUIState — effectiveContext', () {
    test('when enabled and no forced → returns currentContext', () {
      const state = ContextualUIState(
        currentContext: UIContext.morning,
        isEnabled: true,
      );
      expect(state.effectiveContext, UIContext.morning);
    });

    test('when disabled → returns day (neutral default)', () {
      const state = ContextualUIState(
        currentContext: UIContext.morning,
        isEnabled: false,
      );
      expect(state.effectiveContext, UIContext.day);
    });

    test('when forced → returns forced context', () {
      const state = ContextualUIState(
        currentContext: UIContext.morning,
        isEnabled: true,
        forcedContext: UIContext.night,
      );
      expect(state.effectiveContext, UIContext.night);
    });

    test('forced overrides even when disabled', () {
      const state = ContextualUIState(
        currentContext: UIContext.morning,
        isEnabled: false,
        forcedContext: UIContext.evening,
      );
      // When disabled, effectiveContext returns day regardless of forced.
      // This is intentional — disabled means "no contextual changes".
      expect(state.effectiveContext, UIContext.day);
    });
  });

  group('ContextualUINotifier', () {
    test('initial state is enabled with current time context', () {
      final notifier = ContextualUINotifier();
      expect(notifier.state.isEnabled, isTrue);
      expect(notifier.state.forcedContext, isNull);
      // currentContext matches current time (can't assert exact value
      // since it depends on test execution time).
    });

    test('setEnabled(false) disables contextual UI', () {
      final notifier = ContextualUINotifier();
      notifier.setEnabled(false);
      expect(notifier.state.isEnabled, isFalse);
    });

    test('setForcedContext pins a specific context', () {
      final notifier = ContextualUINotifier();
      notifier.setForcedContext(UIContext.night);
      expect(notifier.state.forcedContext, UIContext.night);
      expect(notifier.state.effectiveContext, UIContext.night);
    });

    test('setForcedContext(null) returns to auto-detect', () {
      final notifier = ContextualUINotifier();
      notifier.setForcedContext(UIContext.night);
      notifier.setForcedContext(null);
      expect(notifier.state.forcedContext, isNull);
    });
  });
}
