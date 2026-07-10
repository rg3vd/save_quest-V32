/// Batch 12 — Contextual UI (F34).
///
/// Time-aware interface that changes the dashboard layout based on
/// the current time of day. Each time slot highlights the most
/// relevant features for that part of the day.
///
/// Slots:
///   - morning   (07:00–10:00): brief + goal progress
///   - day       (10:00–18:00): debts + scanner focus
///   - evening   (18:00–23:00): gamification (quests, XP, wheel)
///   - night     (23:00–07:00): minimal dark mode, status only
///
/// The user can override the context in Settings (force a specific slot
/// or disable contextual UI entirely). Default: enabled.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Time-of-day context that determines which UI elements to highlight.
enum UIContext {
  /// Morning: 07:00–10:00. Show brief + goal progress.
  morning,

  /// Day: 10:00–18:00. Focus on debts + scanner.
  day,

  /// Evening: 18:00–23:00. Gamification focus.
  evening,

  /// Night: 23:00–07:00. Minimal dark mode.
  night,
}

/// Extension to get user-facing labels for each context.
extension UIContextX on UIContext {
  String get label {
    switch (this) {
      case UIContext.morning:
        return 'Ранок';
      case UIContext.day:
        return 'День';
      case UIContext.evening:
        return 'Вечір';
      case UIContext.night:
        return 'Ніч';
    }
  }

  String get emoji {
    switch (this) {
      case UIContext.morning:
        return '🌅';
      case UIContext.day:
        return '☀️';
      case UIContext.evening:
        return '🌆';
      case UIContext.night:
        return '🌙';
    }
  }

  /// Which dashboard sections to show prominently.
  List<String> get highlightedSections {
    switch (this) {
      case UIContext.morning:
        return ['goal_progress', 'daily_brief', 'streak'];
      case UIContext.day:
        return ['debts', 'scanner', 'price_alerts'];
      case UIContext.evening:
        return ['quests', 'xp', 'daily_spin', 'achievements'];
      case UIContext.night:
        return ['status_only'];
    }
  }

  /// Whether to use ultra-dark theme (night mode).
  bool get isMinimalMode => this == UIContext.night;
}

/// Pure function: determine the UI context from a DateTime.
/// Trivially testable.
UIContext contextFromTime(DateTime time) {
  final hour = time.hour;
  if (hour >= 7 && hour < 10) return UIContext.morning;
  if (hour >= 10 && hour < 18) return UIContext.day;
  if (hour >= 18 && hour < 23) return UIContext.evening;
  return UIContext.night;
}

/// State of the contextual UI system.
class ContextualUIState {
  /// Current active context.
  final UIContext currentContext;

  /// Whether contextual UI is enabled (user can disable in settings).
  final bool isEnabled;

  /// Forced context (null = auto-detect from time).
  /// User can pin a specific context in settings.
  final UIContext? forcedContext;

  const ContextualUIState({
    required this.currentContext,
    required this.isEnabled,
    this.forcedContext,
  });

  /// The effective context that the UI should use.
  /// If disabled, returns [UIContext.day] as the neutral default.
  UIContext get effectiveContext {
    if (!isEnabled) return UIContext.day;
    return forcedContext ?? currentContext;
  }

  ContextualUIState copyWith({
    UIContext? currentContext,
    bool? isEnabled,
    UIContext? forcedContext,
  }) {
    return ContextualUIState(
      currentContext: currentContext ?? this.currentContext,
      isEnabled: isEnabled ?? this.isEnabled,
      forcedContext: forcedContext,
    );
  }
}

/// Notifier that manages contextual UI state.
class ContextualUINotifier extends StateNotifier<ContextualUIState> {
  ContextualUINotifier()
      : super(ContextualUIState(
          currentContext: contextFromTime(DateTime.now()),
          isEnabled: true,
        ));

  /// Update the current context based on the current time.
  /// Called by the dashboard on build/refresh.
  void refresh() {
    if (!state.isEnabled || state.forcedContext != null) return;
    final newContext = contextFromTime(DateTime.now());
    if (newContext != state.currentContext) {
      state = state.copyWith(currentContext: newContext);
    }
  }

  /// Enable/disable contextual UI.
  void setEnabled(bool enabled) {
    state = state.copyWith(isEnabled: enabled);
  }

  /// Force a specific context (null = auto-detect).
  void setForcedContext(UIContext? context) {
    state = state.copyWith(forcedContext: context);
  }
}

/// Riverpod provider for contextual UI state.
final contextualUIProvider =
    StateNotifierProvider<ContextualUINotifier, ContextualUIState>((ref) {
  return ContextualUINotifier();
});
