/// Batch 12 — Auto-Save Rules Engine (F29).
///
/// Evaluates user-defined rules and creates deposit records when
/// conditions are met. Does NOT perform real money transfers —
/// only records deposits in Drift (simulated transfer).
///
/// Rule types:
///   - schedule: "Кожен понеділок → +200₴" — checked daily
///   - event: "При закритті боргу → 10%" — triggered by EventBus
///   - threshold: "Коли total_savings > 5000₴ → 1000₴" — checked after each deposit
///
/// IMPORTANT: This service creates deposits via DepositService with
/// ActionContext.standard. No gamification XP is awarded for auto-save
/// deposits (to prevent farming). The deposit note is prefixed with
/// "Auto-Save: " for audit trail.
library;

import 'dart:convert';
import 'package:uuid/uuid.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/database.dart';
import '../providers/providers.dart';
import '../providers/services_provider.dart';
import 'deposits/deposit_service.dart';
import 'deposits/deposit_result.dart';

/// Parsed rule configuration. Deserialized from [AutoSaveRule.configJson].
class RuleConfig {
  /// For 'schedule': day of week (1=Mon .. 7=Sun).
  final int? dayOfWeek;

  /// For 'schedule': hour of day (0-23).
  final int? hour;

  /// For 'event': trigger name ('debt_closed', 'deposit_made', 'level_up').
  final String? trigger;

  /// For 'event': percentage of trigger amount (0-100).
  final int? percentage;

  /// For 'threshold': metric name ('total_savings', 'goal_amount').
  final String? metric;

  /// For 'threshold': threshold value in kopecks.
  final int? thresholdValue;

  const RuleConfig({
    this.dayOfWeek,
    this.hour,
    this.trigger,
    this.percentage,
    this.metric,
    this.thresholdValue,
  });

  factory RuleConfig.fromJson(String jsonStr) {
    final json = jsonDecode(jsonStr) as Map<String, dynamic>;
    return RuleConfig(
      dayOfWeek: json['dayOfWeek'] as int?,
      hour: json['hour'] as int?,
      trigger: json['trigger'] as String?,
      percentage: json['percentage'] as int?,
      metric: json['metric'] as String?,
      thresholdValue: json['value'] as int?,
    );
  }

  String toJson() => jsonEncode({
        if (dayOfWeek != null) 'dayOfWeek': dayOfWeek,
        if (hour != null) 'hour': hour,
        if (trigger != null) 'trigger': trigger,
        if (percentage != null) 'percentage': percentage,
        if (metric != null) 'metric': metric,
        if (thresholdValue != null) 'value': thresholdValue,
      });
}

/// Result of evaluating a single rule.
class RuleEvaluationResult {
  final bool shouldExecute;
  final int? amountCents;
  final String? reason;

  const RuleEvaluationResult({
    required this.shouldExecute,
    this.amountCents,
    this.reason,
  });

  const RuleEvaluationResult.no({String? reason})
      : shouldExecute = false,
        amountCents = null,
        reason = reason;

  const RuleEvaluationResult.yes({required int amount, String? reason})
      : shouldExecute = true,
        amountCents = amount,
        reason = reason;
}

/// Event types that can trigger 'event' rules.
enum AutoSaveTrigger {
  debtClosed,
  depositMade,
  levelUp,
}

/// Pure-function rule evaluator. No I/O, trivially testable.
class RuleEvaluator {
  const RuleEvaluator();

  /// Evaluate a 'schedule' rule against the current time.
  /// Returns [RuleEvaluationResult.yes] if today matches dayOfWeek
  /// AND the rule hasn't been executed today yet.
  RuleEvaluationResult evaluateSchedule({
    required AutoSaveRule rule,
    required DateTime now,
  }) {
    if (!rule.isActive) {
      return const RuleEvaluationResult.no(reason: 'rule is paused');
    }

    final config = RuleConfig.fromJson(rule.configJson);

    // Check day of week (1=Mon .. 7=Sun; DateTime.weekday uses same).
    if (config.dayOfWeek != null && now.weekday != config.dayOfWeek) {
      return const RuleEvaluationResult.no(reason: 'not scheduled for today');
    }

    // Check if already executed today.
    if (rule.lastExecutedAt != null) {
      final lastDate = DateTime(
        rule.lastExecutedAt!.year,
        rule.lastExecutedAt!.month,
        rule.lastExecutedAt!.day,
      );
      final today = DateTime(now.year, now.month, now.day);
      if (lastDate == today) {
        return const RuleEvaluationResult.no(reason: 'already executed today');
      }
    }

    return RuleEvaluationResult.yes(
      amount: rule.amountCents,
      reason: 'schedule match',
    );
  }

  /// Evaluate an 'event' rule against a trigger event.
  /// Returns [RuleEvaluationResult.yes] if the trigger matches.
  RuleEvaluationResult evaluateEvent({
    required AutoSaveRule rule,
    required AutoSaveTrigger trigger,
    required int triggerAmountCents,
  }) {
    if (!rule.isActive) {
      return const RuleEvaluationResult.no(reason: 'rule is paused');
    }

    final config = RuleConfig.fromJson(rule.configJson);
    if (config.trigger == null) {
      return const RuleEvaluationResult.no(reason: 'no trigger configured');
    }

    final triggerMatches = _triggerMatches(config.trigger!, trigger);
    if (!triggerMatches) {
      return const RuleEvaluationResult.no(reason: 'trigger does not match');
    }

    // For percentage-based rules, calculate the amount.
    if (config.percentage != null && config.percentage! > 0) {
      final calculatedAmount =
          (triggerAmountCents * config.percentage! / 100).round();
      return RuleEvaluationResult.yes(
        amount: calculatedAmount,
        reason: 'event ${trigger.name} triggered, ${config.percentage}% of $triggerAmountCents',
      );
    }

    // Fixed amount.
    return RuleEvaluationResult.yes(
      amount: rule.amountCents,
      reason: 'event ${trigger.name} triggered',
    );
  }

  /// Evaluate a 'threshold' rule against current metrics.
  RuleEvaluationResult evaluateThreshold({
    required AutoSaveRule rule,
    required int totalSavingsCents,
    required int goalCurrentAmountCents,
  }) {
    if (!rule.isActive) {
      return const RuleEvaluationResult.no(reason: 'rule is paused');
    }

    final config = RuleConfig.fromJson(rule.configJson);
    if (config.metric == null || config.thresholdValue == null) {
      return const RuleEvaluationResult.no(reason: 'no threshold configured');
    }

    int currentValue;
    switch (config.metric) {
      case 'total_savings':
        currentValue = totalSavingsCents;
        break;
      case 'goal_amount':
        currentValue = goalCurrentAmountCents;
        break;
      default:
        return const RuleEvaluationResult.no(reason: 'unknown metric');
    }

    if (currentValue < config.thresholdValue!) {
      return const RuleEvaluationResult.no(reason: 'below threshold');
    }

    return RuleEvaluationResult.yes(
      amount: rule.amountCents,
      reason: 'threshold ${config.metric} >= ${config.thresholdValue}',
    );
  }

  bool _triggerMatches(String configTrigger, AutoSaveTrigger actual) {
    switch (configTrigger) {
      case 'debt_closed':
        return actual == AutoSaveTrigger.debtClosed;
      case 'deposit_made':
        return actual == AutoSaveTrigger.depositMade;
      case 'level_up':
        return actual == AutoSaveTrigger.levelUp;
      default:
        return false;
    }
  }
}

/// Service that orchestrates rule evaluation + deposit creation.
class AutoSaveRulesEngine {
  final AppDatabase _db;
  final DepositService _depositService;
  final Uuid _uuid;
  final RuleEvaluator _evaluator;

  AutoSaveRulesEngine({
    required AppDatabase db,
    required DepositService depositService,
    Uuid? uuid,
    RuleEvaluator? evaluator,
  })  : _db = db,
        _depositService = depositService,
        _uuid = uuid ?? const Uuid(),
        _evaluator = evaluator ?? const RuleEvaluator();

  /// Check all 'schedule' rules and execute matching ones.
  /// Called by WorkManager daily (or on app launch).
  Future<int> runScheduledChecks({DateTime? now}) async {
    final currentTime = now ?? DateTime.now();
    final rules = await _db.getActiveAutoSaveRules();
    int executedCount = 0;

    for (final rule in rules) {
      if (rule.ruleType != 'schedule') continue;

      final result = _evaluator.evaluateSchedule(
        rule: rule,
        now: currentTime,
      );

      if (result.shouldExecute && result.amountCents != null) {
        await _executeRule(rule, result.amountCents!);
        executedCount++;
      }
    }

    return executedCount;
  }

  /// Trigger 'event' rules matching [trigger].
  /// Called by EventBus when a debt is closed, deposit made, etc.
  Future<int> triggerEvent({
    required AutoSaveTrigger trigger,
    required int triggerAmountCents,
  }) async {
    final rules = await _db.getActiveAutoSaveRules();
    int executedCount = 0;

    for (final rule in rules) {
      if (rule.ruleType != 'event') continue;

      final result = _evaluator.evaluateEvent(
        rule: rule,
        trigger: trigger,
        triggerAmountCents: triggerAmountCents,
      );

      if (result.shouldExecute && result.amountCents != null) {
        await _executeRule(rule, result.amountCents!);
        executedCount++;
      }
    }

    return executedCount;
  }

  /// Check 'threshold' rules after a deposit is made.
  Future<int> runThresholdChecks() async {
    final rules = await _db.getActiveAutoSaveRules();
    final goals = await _db.getAllGoals();
    final totalSavings = goals.fold<int>(0, (s, g) => s + g.currentAmount);
    int executedCount = 0;

    for (final rule in rules) {
      if (rule.ruleType != 'threshold') continue;

      final goal = goals.where((g) => g.id == rule.goalId).firstOrNull;
      final goalAmount = goal?.currentAmount ?? 0;

      final result = _evaluator.evaluateThreshold(
        rule: rule,
        totalSavingsCents: totalSavings,
        goalCurrentAmountCents: goalAmount,
      );

      if (result.shouldExecute && result.amountCents != null) {
        await _executeRule(rule, result.amountCents!);
        executedCount++;
      }
    }

    return executedCount;
  }

  /// Create a deposit for the rule + mark as executed.
  /// Uses ActionContext.standard (no XP farming).
  Future<void> _executeRule(AutoSaveRule rule, int amountCents) async {
    await _depositService.createDeposit(
      amount: amountCents / 100.0,
      goalAPercent: 100.0, // 100% to the rule's target goal
      note: 'Auto-Save: ${rule.name}',
    );

    await _db.markRuleExecuted(rule.id, DateTime.now());
  }

  /// Create a new auto-save rule.
  Future<void> createRule({
    required String name,
    required String ruleType,
    required String goalId,
    required int amountCents,
    required RuleConfig config,
  }) async {
    final now = DateTime.now();
    await _db.insertAutoSaveRule(AutoSaveRule(
      id: _uuid.v4(),
      name: name,
      ruleType: ruleType,
      goalId: goalId,
      amountCents: amountCents,
      configJson: config.toJson(),
      isActive: true,
      lastExecutedAt: null,
      createdAt: now,
      updatedAt: now,
      isSynced: false,
      serverVersion: 0,
    ));
  }

  /// Toggle a rule's active state.
  Future<void> toggleRule(String ruleId) async {
    final rules = await _db.getAllAutoSaveRules();
    final rule = rules.where((r) => r.id == ruleId).firstOrNull;
    if (rule == null) return;

    await _db.updateAutoSaveRule(rule.copyWith(
      isActive: !rule.isActive,
      updatedAt: Value(DateTime.now()),
      isSynced: false,
    ));
  }

  /// Delete a rule.
  Future<void> deleteRule(String ruleId) async {
    await _db.deleteAutoSaveRule(ruleId);
  }
}

/// Riverpod provider for [AutoSaveRulesEngine].
final autoSaveRulesEngineProvider = Provider<AutoSaveRulesEngine>((ref) {
  final db = ref.watch(databaseProvider);
  final depositService = ref.watch(depositServiceProvider) as DepositService;
  return AutoSaveRulesEngine(db: db, depositService: depositService);
});

/// Riverpod provider for watching all auto-save rules (UI).
final autoSaveRulesProvider = StreamProvider<List<AutoSaveRule>>((ref) {
  final db = ref.watch(databaseProvider);
  return db.watchAllAutoSaveRules();
});
