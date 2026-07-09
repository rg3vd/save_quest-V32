/// Batch 12 — Auto-Save Rules Engine tests.
///
/// Tests the pure-function [RuleEvaluator] + integration with
/// in-memory Drift DB + [AutoSaveRulesEngine].
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:piggyvault/core/services/auto_save_rules_engine.dart';
import 'package:piggyvault/core/services/deposits/deposit_service.dart';
import 'package:piggyvault/data/database.dart';

import '../../helpers/test_database.dart';

void main() {
  late AppDatabase db;
  late DepositService depositService;

  setUp(() async {
    db = AppDatabase.connect(NativeDatabase.memory());
    await seedCanonicalGoals(db);
    await seedUserProfile(db);
    depositService = DepositService(db: db);
  });

  tearDown(() async => db.close());

  // ── RuleEvaluator (pure functions) ──────────────────────────────

  group('RuleEvaluator — schedule rules', () {
    const evaluator = RuleEvaluator();

    AutoSaveRule makeScheduleRule({
      required String id,
      int dayOfWeek = 1, // Monday
      int amountCents = 20000,
      DateTime? lastExecutedAt,
      bool isActive = true,
    }) {
      final config = RuleConfig(dayOfWeek: dayOfWeek, hour: 9).toJson();
      return AutoSaveRule(
        id: id,
        name: 'Test schedule rule',
        ruleType: 'schedule',
        goalId: 'goal_a',
        amountCents: amountCents,
        configJson: config,
        isActive: isActive,
        lastExecutedAt: lastExecutedAt,
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
        isSynced: false,
        serverVersion: 0,
      );
    }

    test('matches when day of week matches and not yet executed', () {
      final rule = makeScheduleRule(id: 'r1', dayOfWeek: 1);
      // Monday July 7, 2026
      final monday = DateTime(2026, 7, 6, 10, 0);
      final result = evaluator.evaluateSchedule(rule: rule, now: monday);
      expect(result.shouldExecute, isTrue);
      expect(result.amountCents, 20000);
    });

    test('does not match when day of week differs', () {
      final rule = makeScheduleRule(id: 'r2', dayOfWeek: 1); // Monday
      // Tuesday July 8, 2026
      final tuesday = DateTime(2026, 7, 7, 10, 0);
      final result = evaluator.evaluateSchedule(rule: rule, now: tuesday);
      expect(result.shouldExecute, isFalse);
    });

    test('does not match when already executed today', () {
      final today = DateTime(2026, 7, 6, 10, 0);
      final rule = makeScheduleRule(
        id: 'r3',
        dayOfWeek: 1,
        lastExecutedAt: DateTime(2026, 7, 6, 8, 0), // earlier today
      );
      final result = evaluator.evaluateSchedule(rule: rule, now: today);
      expect(result.shouldExecute, isFalse);
      expect(result.reason, contains('already executed'));
    });

    test('matches when last executed was a different day', () {
      final rule = makeScheduleRule(
        id: 'r4',
        dayOfWeek: 1,
        lastExecutedAt: DateTime(2026, 6, 30, 8, 0), // previous Monday
      );
      final thisMonday = DateTime(2026, 7, 6, 10, 0);
      final result = evaluator.evaluateSchedule(rule: rule, now: thisMonday);
      expect(result.shouldExecute, isTrue);
    });

    test('does not match when rule is paused', () {
      final rule = makeScheduleRule(id: 'r5', isActive: false);
      final result = evaluator.evaluateSchedule(
          rule: rule, now: DateTime(2026, 7, 6));
      expect(result.shouldExecute, isFalse);
      expect(result.reason, contains('paused'));
    });
  });

  group('RuleEvaluator — event rules', () {
    const evaluator = RuleEvaluator();

    AutoSaveRule makeEventRule({
      required String id,
      String trigger = 'debt_closed',
      int? percentage,
      int amountCents = 5000,
    }) {
      final config = RuleConfig(
        trigger: trigger,
        percentage: percentage,
      ).toJson();
      return AutoSaveRule(
        id: id,
        name: 'Test event rule',
        ruleType: 'event',
        goalId: 'goal_a',
        amountCents: amountCents,
        configJson: config,
        isActive: true,
        lastExecutedAt: null,
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
        isSynced: false,
        serverVersion: 0,
      );
    }

    test('matches when trigger matches (debt_closed)', () {
      final rule = makeEventRule(id: 'e1', trigger: 'debt_closed');
      final result = evaluator.evaluateEvent(
        rule: rule,
        trigger: AutoSaveTrigger.debtClosed,
        triggerAmountCents: 100000,
      );
      expect(result.shouldExecute, isTrue);
    });

    test('does not match when trigger differs', () {
      final rule = makeEventRule(id: 'e2', trigger: 'debt_closed');
      final result = evaluator.evaluateEvent(
        rule: rule,
        trigger: AutoSaveTrigger.depositMade,
        triggerAmountCents: 100000,
      );
      expect(result.shouldExecute, isFalse);
    });

    test('percentage-based: 10% of 1000 UAH = 100 UAH', () {
      final rule = makeEventRule(
        id: 'e3',
        percentage: 10,
        amountCents: 0, // unused for percentage
      );
      final result = evaluator.evaluateEvent(
        rule: rule,
        trigger: AutoSaveTrigger.debtClosed,
        triggerAmountCents: 100000, // 1000 UAH
      );
      expect(result.shouldExecute, isTrue);
      expect(result.amountCents, 10000); // 100 UAH
    });

    test('fixed amount: uses rule.amountCents', () {
      final rule = makeEventRule(id: 'e4', amountCents: 5000);
      final result = evaluator.evaluateEvent(
        rule: rule,
        trigger: AutoSaveTrigger.debtClosed,
        triggerAmountCents: 100000,
      );
      expect(result.shouldExecute, isTrue);
      expect(result.amountCents, 5000);
    });
  });

  group('RuleEvaluator — threshold rules', () {
    const evaluator = RuleEvaluator();

    AutoSaveRule makeThresholdRule({
      required String id,
      String metric = 'total_savings',
      int thresholdValue = 500000,
      int amountCents = 100000,
    }) {
      final config = RuleConfig(metric: metric, thresholdValue: thresholdValue).toJson();
      return AutoSaveRule(
        id: id,
        name: 'Test threshold rule',
        ruleType: 'threshold',
        goalId: 'goal_a',
        amountCents: amountCents,
        configJson: config,
        isActive: true,
        lastExecutedAt: null,
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
        isSynced: false,
        serverVersion: 0,
      );
    }

    test('matches when total_savings >= threshold', () {
      final rule = makeThresholdRule(id: 't1', thresholdValue: 500000);
      final result = evaluator.evaluateThreshold(
        rule: rule,
        totalSavingsCents: 600000,
        goalCurrentAmountCents: 300000,
      );
      expect(result.shouldExecute, isTrue);
    });

    test('does not match when below threshold', () {
      final rule = makeThresholdRule(id: 't2', thresholdValue: 500000);
      final result = evaluator.evaluateThreshold(
        rule: rule,
        totalSavingsCents: 400000,
        goalCurrentAmountCents: 200000,
      );
      expect(result.shouldExecute, isFalse);
    });

    test('goal_amount metric checks goal currentAmount', () {
      final rule = makeThresholdRule(
        id: 't3',
        metric: 'goal_amount',
        thresholdValue: 300000,
      );
      final result = evaluator.evaluateThreshold(
        rule: rule,
        totalSavingsCents: 100000,
        goalCurrentAmountCents: 350000, // above threshold
      );
      expect(result.shouldExecute, isTrue);
    });
  });

  // ── AutoSaveRulesEngine (integration) ───────────────────────────

  group('AutoSaveRulesEngine — integration', () {
    late AutoSaveRulesEngine engine;

    setUp(() {
      engine = AutoSaveRulesEngine(
        db: db,
        depositService: depositService,
      );
    });

    test('createRule inserts a rule in the DB', () async {
      await engine.createRule(
        name: 'Monday deposit',
        ruleType: 'schedule',
        goalId: 'goal_a',
        amountCents: 20000,
        config: const RuleConfig(dayOfWeek: 1, hour: 9),
      );

      final rules = await db.getAllAutoSaveRules();
      expect(rules, hasLength(1));
      expect(rules.first.name, 'Monday deposit');
      expect(rules.first.isActive, isTrue);
    });

    test('toggleRule pauses an active rule', () async {
      await engine.createRule(
        name: 'Test toggle',
        ruleType: 'schedule',
        goalId: 'goal_a',
        amountCents: 20000,
        config: const RuleConfig(dayOfWeek: 1),
      );

      var rules = await db.getAllAutoSaveRules();
      final ruleId = rules.first.id;

      await engine.toggleRule(ruleId);
      rules = await db.getAllAutoSaveRules();
      expect(rules.first.isActive, isFalse);

      await engine.toggleRule(ruleId);
      rules = await db.getAllAutoSaveRules();
      expect(rules.first.isActive, isTrue);
    });

    test('deleteRule removes the rule', () async {
      await engine.createRule(
        name: 'To delete',
        ruleType: 'schedule',
        goalId: 'goal_a',
        amountCents: 20000,
        config: const RuleConfig(dayOfWeek: 1),
      );

      var rules = await db.getAllAutoSaveRules();
      await engine.deleteRule(rules.first.id);
      rules = await db.getAllAutoSaveRules();
      expect(rules, isEmpty);
    });

    test('runScheduledChecks executes matching schedule rule', () async {
      await engine.createRule(
        name: 'Monday deposit',
        ruleType: 'schedule',
        goalId: 'goal_a',
        amountCents: 20000,
        config: const RuleConfig(dayOfWeek: 1),
      );

      // Monday July 7, 2026
      final monday = DateTime(2026, 7, 6, 10, 0);
      final count = await engine.runScheduledChecks(now: monday);

      expect(count, 1);

      // Verify deposit was created.
      final deposits = await db.getAllDeposits();
      expect(deposits, hasLength(1));
      expect(deposits.first.amount, 20000);
      expect(deposits.first.note, contains('Auto-Save'));
    });

    test('runScheduledChecks skips non-matching day', () async {
      await engine.createRule(
        name: 'Monday deposit',
        ruleType: 'schedule',
        goalId: 'goal_a',
        amountCents: 20000,
        config: const RuleConfig(dayOfWeek: 1),
      );

      // Tuesday July 8, 2026
      final tuesday = DateTime(2026, 7, 7, 10, 0);
      final count = await engine.runScheduledChecks(now: tuesday);

      expect(count, 0);
      expect(await db.getAllDeposits(), isEmpty);
    });

    test('triggerEvent executes matching event rule with percentage', () async {
      await engine.createRule(
        name: 'Debt closed → 10% to goal',
        ruleType: 'event',
        goalId: 'goal_a',
        amountCents: 0,
        config: const RuleConfig(trigger: 'debt_closed', percentage: 10),
      );

      final count = await engine.triggerEvent(
        trigger: AutoSaveTrigger.debtClosed,
        triggerAmountCents: 100000, // 1000 UAH
      );

      expect(count, 1);
      final deposits = await db.getAllDeposits();
      expect(deposits.first.amount, 10000); // 10% of 100000
    });

    test('triggerEvent does not fire for wrong trigger', () async {
      await engine.createRule(
        name: 'Debt closed rule',
        ruleType: 'event',
        goalId: 'goal_a',
        amountCents: 5000,
        config: const RuleConfig(trigger: 'debt_closed'),
      );

      final count = await engine.triggerEvent(
        trigger: AutoSaveTrigger.depositMade,
        triggerAmountCents: 100000,
      );

      expect(count, 0);
    });

    test('paused rules are not executed', () async {
      await engine.createRule(
        name: 'Paused rule',
        ruleType: 'schedule',
        goalId: 'goal_a',
        amountCents: 20000,
        config: const RuleConfig(dayOfWeek: 1),
      );

      // Pause the rule.
      final rules = await db.getAllAutoSaveRules();
      await engine.toggleRule(rules.first.id);

      final monday = DateTime(2026, 7, 6, 10, 0);
      final count = await engine.runScheduledChecks(now: monday);

      expect(count, 0);
    });
  });

  group('RuleConfig — JSON serialization', () {
    test('roundtrip schedule config', () {
      const config = RuleConfig(dayOfWeek: 3, hour: 14);
      final json = config.toJson();
      final restored = RuleConfig.fromJson(json);
      expect(restored.dayOfWeek, 3);
      expect(restored.hour, 14);
    });

    test('roundtrip event config', () {
      const config = RuleConfig(trigger: 'debt_closed', percentage: 15);
      final json = config.toJson();
      final restored = RuleConfig.fromJson(json);
      expect(restored.trigger, 'debt_closed');
      expect(restored.percentage, 15);
    });

    test('roundtrip threshold config', () {
      const config = RuleConfig(metric: 'total_savings', thresholdValue: 500000);
      final json = config.toJson();
      final restored = RuleConfig.fromJson(json);
      expect(restored.metric, 'total_savings');
      expect(restored.thresholdValue, 500000);
    });
  });
}
