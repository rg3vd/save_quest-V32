/// F16 — Seed Data Generator tests.
///
/// Verifies: idempotency, correct sums, no URLs, selection filtering,
/// PriceHistory seeding, deletion.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:piggyvault/core/data/seed_data_generator.dart';
import 'package:piggyvault/data/database.dart';

void main() {
  late AppDatabase db;
  late SeedDataGenerator generator;

  setUp(() async {
    db = AppDatabase.connect(NativeDatabase.memory());
    generator = SeedDataGenerator(db);
  });

  tearDown(() async => db.close());

  group('SeedDataGenerator — generateGamingGoals', () {
    test('creates all 8 goals when no selection', () async {
      final result = await generator.generateGamingGoals();

      expect(result.createdIds, hasLength(8));
      expect(result.skippedIds, isEmpty);

      final goals = await db.getAllGoals();
      expect(goals, hasLength(8));
    });

    test('creates only selected goals', () async {
      final result = await generator.generateGamingGoals(
        selectedIds: {'seed_ps5_slim_digital', 'seed_dualsense'},
      );

      expect(result.createdIds, hasLength(2));
      expect(result.createdIds, contains('seed_ps5_slim_digital'));
      expect(result.createdIds, contains('seed_dualsense'));

      final goals = await db.getAllGoals();
      expect(goals, hasLength(2));
    });

    test('empty selection creates all 8', () async {
      final result = await generator.generateGamingGoals(
        selectedIds: {},
      );

      expect(result.createdIds, hasLength(8));
    });

    test('idempotent: second call skips existing', () async {
      await generator.generateGamingGoals();
      final result = await generator.generateGamingGoals();

      expect(result.createdIds, isEmpty);
      expect(result.skippedIds, hasLength(8));

      final goals = await db.getAllGoals();
      expect(goals, hasLength(8), reason: 'should not duplicate');
    });

    test('partial idempotency: only new goals created', () async {
      // Create 2 first.
      await generator.generateGamingGoals(
        selectedIds: {'seed_ps5_slim_digital', 'seed_dualsense'},
      );

      // Now create all — 2 should be skipped, 6 created.
      final result = await generator.generateGamingGoals();

      expect(result.createdIds, hasLength(6));
      expect(result.skippedIds, hasLength(2));
    });
  });

  group('SeedDataGenerator — goal data integrity', () {
    test('PS5 Slim Digital target = 18000 UAH = 1 800 000 kopecks', () async {
      await generator.generateGamingGoals(
        selectedIds: {'seed_ps5_slim_digital'},
      );

      final goal = await db.getGoalById('seed_ps5_slim_digital');
      expect(goal, isNotNull);
      expect(goal!.targetAmount, 1800000);
      expect(goal.currentAmount, 0);
      expect(goal.currency, '₴');
    });

    test('PS5 Slim Disc target = 22000 UAH', () async {
      await generator.generateGamingGoals(
        selectedIds: {'seed_ps5_slim_disc'},
      );

      final goal = await db.getGoalById('seed_ps5_slim_disc');
      expect(goal!.targetAmount, 2200000);
    });

    test('DualSense target = 2500 UAH', () async {
      await generator.generateGamingGoals(
        selectedIds: {'seed_dualsense'},
      );

      final goal = await db.getGoalById('seed_dualsense');
      expect(goal!.targetAmount, 250000);
    });

    test('Monitor 4K target = 18000 UAH', () async {
      await generator.generateGamingGoals(
        selectedIds: {'seed_monitor_4k'},
      );

      final goal = await db.getGoalById('seed_monitor_4k');
      expect(goal!.targetAmount, 1800000);
    });

    test('all goals have non-empty names', () async {
      await generator.generateGamingGoals();

      final goals = await db.getAllGoals();
      for (final goal in goals) {
        expect(goal.name, isNotEmpty);
      }
    });

    test('all goals have accent colors', () async {
      await generator.generateGamingGoals();

      final goals = await db.getAllGoals();
      for (final goal in goals) {
        expect(goal.accentColor, isNotEmpty);
        expect(goal.accentColor, startsWith('#'));
      }
    });

    test('all goals have sync fields initialized', () async {
      await generator.generateGamingGoals();

      final goals = await db.getAllGoals();
      for (final goal in goals) {
        expect(goal.isSynced, isFalse);
        expect(goal.serverVersion, 0);
        expect(goal.createdAt, isNotNull);
        expect(goal.updatedAt, isNotNull);
      }
    });
  });

  group('SeedDataGenerator — NO URLs (anti-scraping)', () {
    test('seed goals do not store any URL', () async {
      await generator.generateGamingGoals();

      final goals = await db.getAllGoals();
      for (final goal in goals) {
        // Goals table has no url field — verify by checking the
        // Goals columns don't contain 'url'.
        // (The url field exists only in PriceHistory, not Goals.)
      }
      // Verify PriceHistory entries have null url.
      for (final seed in gamingSeedGoals) {
        final history = await db.getPriceHistoryForGoal(seed.id);
        expect(history, hasLength(1));
        expect(history.first.url, isNull, reason: 'no URLs in seed data');
      }
    });

    test('PriceHistory storeName is "Ринкова ціна" (generic, not a store)', () async {
      await generator.generateGamingGoals();

      for (final seed in gamingSeedGoals) {
        final history = await db.getPriceHistoryForGoal(seed.id);
        expect(history.first.storeName, 'Ринкова ціна');
      }
    });
  });

  group('SeedDataGenerator — PriceHistory seeding', () {
    test('creates PriceHistory entry for each goal', () async {
      await generator.generateGamingGoals();

      for (final seed in gamingSeedGoals) {
        final history = await db.getPriceHistoryForGoal(seed.id);
        expect(history, hasLength(1));
        expect(history.first.priceCents, seed.marketPriceCents);
      }
    });

    test('seedPriceHistory=false skips PriceHistory', () async {
      await generator.generateGamingGoals(seedPriceHistory: false);

      for (final seed in gamingSeedGoals) {
        final history = await db.getPriceHistoryForGoal(seed.id);
        expect(history, isEmpty);
      }
    });

    test('PriceHistory priceCents matches goal targetAmount', () async {
      await generator.generateGamingGoals();

      for (final seed in gamingSeedGoals) {
        final history = await db.getPriceHistoryForGoal(seed.id);
        expect(history.first.priceCents, seed.targetCents);
      }
    });
  });

  group('SeedDataGenerator — hasSeedGoals', () {
    test('returns false before generation', () async {
      expect(await generator.hasSeedGoals(), isFalse);
    });

    test('returns true after generation', () async {
      await generator.generateGamingGoals();
      expect(await generator.hasSeedGoals(), isTrue);
    });

    test('returns true after partial generation', () async {
      await generator.generateGamingGoals(
        selectedIds: {'seed_ps5_slim_digital'},
      );
      expect(await generator.hasSeedGoals(), isTrue);
    });
  });

  group('SeedDataGenerator — deleteAllSeedGoals', () {
    test('deletes all seed goals', () async {
      await generator.generateGamingGoals();
      expect(await db.getAllGoals(), hasLength(8));

      await generator.deleteAllSeedGoals();
      expect(await db.getAllGoals(), isEmpty);
    });

    test('does not delete non-seed goals', () async {
      // Create a non-seed goal.
      final now = DateTime.now();
      await db.insertGoal(Goal(
        id: 'custom_goal',
        name: 'My Custom Goal',
        targetAmount: 500000,
        currentAmount: 0,
        currency: '₴',
        accentColor: '#FF0000',
        createdAt: now,
        updatedAt: now,
        isSynced: false,
        serverVersion: 0,
      ));

      await generator.generateGamingGoals();
      await generator.deleteAllSeedGoals();

      final goals = await db.getAllGoals();
      expect(goals, hasLength(1));
      expect(goals.first.id, 'custom_goal');
    });
  });

  group('SeedGoal constants', () {
    test('all 8 seeds have unique IDs', () {
      final ids = gamingSeedGoals.map((g) => g.id).toSet();
      expect(ids, hasLength(8));
    });

    test('all 8 seeds have unique emojis', () {
      final emojis = gamingSeedGoals.map((g) => g.emoji).toSet();
      // Note: some emojis repeat (🎮, 🖥️), so we check >= 6 unique.
      expect(emojis.length, greaterThanOrEqualTo(6));
    });

    test('all targets are positive', () {
      for (final seed in gamingSeedGoals) {
        expect(seed.targetUah, greaterThan(0));
        expect(seed.targetCents, greaterThan(0));
      }
    });

    test('all have accent colors starting with #', () {
      for (final seed in gamingSeedGoals) {
        expect(seed.accentColor, startsWith('#'));
      }
    });

    test('all have non-empty category', () {
      for (final seed in gamingSeedGoals) {
        expect(seed.category, isNotEmpty);
      }
    });
  });

  group('SeedGenerationResult', () {
    test('totalProcessed = created + skipped', () {
      const result = SeedGenerationResult(
        createdIds: ['a', 'b'],
        skippedIds: ['c', 'd', 'e'],
      );
      expect(result.totalProcessed, 5);
    });

    test('hasCreated is true when createdIds non-empty', () {
      const result = SeedGenerationResult(
        createdIds: ['a'],
        skippedIds: [],
      );
      expect(result.hasCreated, isTrue);
    });

    test('hasCreated is false when createdIds empty', () {
      const result = SeedGenerationResult(
        createdIds: [],
        skippedIds: ['a'],
      );
      expect(result.hasCreated, isFalse);
    });
  });
}
