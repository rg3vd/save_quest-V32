/// Batch 11 — Price forecast service tests.
///
/// Tests local linear regression fallback (no OpenRouter API call).
/// AI forecast path is tested separately with a mock OpenRouter.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:piggyvault/core/services/price_forecast_service.dart';
import 'package:piggyvault/core/providers/providers.dart';
import 'package:piggyvault/data/database.dart';
import 'package:piggyvault/data/settings_service.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../helpers/test_database.dart';

void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase.connect(NativeDatabase.memory());
    await seedCanonicalGoals(db);
    await seedUserProfile(db);
  });

  tearDown(() async => db.close());

  Future<void> addPriceObservation({
    required String goalId,
    required int priceCents,
    required String storeName,
    required DateTime recordedAt,
    String? customId,
  }) async {
    final now = DateTime.now();
    await db.insertPriceHistory(PriceHistoryData(
      id: customId ?? 'price-${recordedAt.millisecondsSinceEpoch}-${storeName.hashCode}',
      goalId: goalId,
      priceCents: priceCents,
      storeName: storeName,
      url: null,
      recordedAt: recordedAt,
      createdAt: now,
      updatedAt: now,
      isSynced: false,
      serverVersion: 0,
    ));
  }

  group('PriceForecastService — local fallback (no API key)', () {
    test('empty history → unknown trend, null prediction', () async {
      final container = ProviderContainer(overrides: [
        databaseProvider.overrideWithValue(db),
        settingsServiceProvider.overrideWithValue(_FakeSettings()),
      ]);
      addTearDown(container.dispose);

      final service = container.read(priceForecastServiceProvider);
      final forecast = await service.forecast(goalId: 'goal_a');

      expect(forecast.trend, TrendDirection.unknown);
      expect(forecast.predictedPrice, isNull);
      expect(forecast.source, 'none');
      expect(forecast.confidence, 0);
    });

    test('single observation → unknown trend (need 2+)', () async {
      await addPriceObservation(
        goalId: 'goal_a',
        priceCents: 2500000,
        storeName: 'Rozetka',
        recordedAt: DateTime(2026, 7, 1),
      );

      final container = ProviderContainer(overrides: [
        databaseProvider.overrideWithValue(db),
        settingsServiceProvider.overrideWithValue(_FakeSettings()),
      ]);
      addTearDown(container.dispose);

      final service = container.read(priceForecastServiceProvider);
      final forecast = await service.forecast(goalId: 'goal_a');

      expect(forecast.trend, TrendDirection.unknown);
      expect(forecast.source, 'none');
    });

    test('decreasing prices → decreasing trend', () async {
      final base = DateTime(2026, 6, 1);
      await addPriceObservation(
          goalId: 'goal_a', priceCents: 2500000, storeName: 'Rozetka', recordedAt: base);
      await addPriceObservation(
          goalId: 'goal_a',
          priceCents: 2400000,
          storeName: 'Allo',
          recordedAt: base.add(const Duration(days: 30)));
      await addPriceObservation(
          goalId: 'goal_a',
          priceCents: 2300000,
          storeName: 'Comfy',
          recordedAt: base.add(const Duration(days: 60)));

      final container = ProviderContainer(overrides: [
        databaseProvider.overrideWithValue(db),
        settingsServiceProvider.overrideWithValue(_FakeSettings()),
      ]);
      addTearDown(container.dispose);

      final service = container.read(priceForecastServiceProvider);
      final forecast = await service.forecast(goalId: 'goal_a');

      expect(forecast.trend, TrendDirection.decreasing);
      expect(forecast.predictedPrice, isNotNull);
      expect(forecast.predictedPrice!, lessThan(2300000 / 100));
      expect(forecast.source, 'local');
      expect(forecast.confidence, 0.5);
    });

    test('increasing prices → increasing trend', () async {
      final base = DateTime(2026, 6, 1);
      await addPriceObservation(
          goalId: 'goal_a', priceCents: 2000000, storeName: 'Rozetka', recordedAt: base);
      await addPriceObservation(
          goalId: 'goal_a',
          priceCents: 2200000,
          storeName: 'Allo',
          recordedAt: base.add(const Duration(days: 30)));
      await addPriceObservation(
          goalId: 'goal_a',
          priceCents: 2400000,
          storeName: 'Comfy',
          recordedAt: base.add(const Duration(days: 60)));

      final container = ProviderContainer(overrides: [
        databaseProvider.overrideWithValue(db),
        settingsServiceProvider.overrideWithValue(_FakeSettings()),
      ]);
      addTearDown(container.dispose);

      final service = container.read(priceForecastServiceProvider);
      final forecast = await service.forecast(goalId: 'goal_a');

      expect(forecast.trend, TrendDirection.increasing);
      expect(forecast.predictedPrice!, greaterThan(2400000 / 100));
    });

    test('stable prices → stable trend', () async {
      final base = DateTime(2026, 6, 1);
      await addPriceObservation(
          goalId: 'goal_a', priceCents: 2500000, storeName: 'Rozetka', recordedAt: base);
      await addPriceObservation(
          goalId: 'goal_a',
          priceCents: 2500100,
          storeName: 'Allo',
          recordedAt: base.add(const Duration(days: 30)));
      await addPriceObservation(
          goalId: 'goal_a',
          priceCents: 2499900,
          storeName: 'Comfy',
          recordedAt: base.add(const Duration(days: 60)));

      final container = ProviderContainer(overrides: [
        databaseProvider.overrideWithValue(db),
        settingsServiceProvider.overrideWithValue(_FakeSettings()),
      ]);
      addTearDown(container.dispose);

      final service = container.read(priceForecastServiceProvider);
      final forecast = await service.forecast(goalId: 'goal_a');

      expect(forecast.trend, TrendDirection.stable);
    });

    test('summary contains predicted price', () async {
      final base = DateTime(2026, 6, 1);
      await addPriceObservation(
          goalId: 'goal_a', priceCents: 2500000, storeName: 'Rozetka', recordedAt: base);
      await addPriceObservation(
          goalId: 'goal_a',
          priceCents: 2300000,
          storeName: 'Allo',
          recordedAt: base.add(const Duration(days: 30)));

      final container = ProviderContainer(overrides: [
        databaseProvider.overrideWithValue(db),
        settingsServiceProvider.overrideWithValue(_FakeSettings()),
      ]);
      addTearDown(container.dispose);

      final service = container.read(priceForecastServiceProvider);
      final forecast = await service.forecast(goalId: 'goal_a');

      expect(forecast.summary, isNotEmpty);
      expect(forecast.summary, contains('грн'));
    });

    test('all observations on same day → stable, no slope', () async {
      final sameDay = DateTime(2026, 7, 1);
      await addPriceObservation(
          goalId: 'goal_a', priceCents: 2500000, storeName: 'Rozetka', recordedAt: sameDay);
      await addPriceObservation(
          goalId: 'goal_a', priceCents: 2400000, storeName: 'Allo', recordedAt: sameDay.add(const Duration(hours: 1)));

      final container = ProviderContainer(overrides: [
        databaseProvider.overrideWithValue(db),
        settingsServiceProvider.overrideWithValue(_FakeSettings()),
      ]);
      addTearDown(container.dispose);

      final service = container.read(priceForecastServiceProvider);
      final forecast = await service.forecast(goalId: 'goal_a');

      expect(forecast.trend, TrendDirection.stable);
      expect(forecast.confidence, 0.3);
    });
  });

  group('PriceForecast — TrendDirection', () {
    test('all 4 directions exist', () {
      expect(TrendDirection.values.length, 4);
      expect(TrendDirection.values, contains(TrendDirection.decreasing));
      expect(TrendDirection.values, contains(TrendDirection.increasing));
      expect(TrendDirection.values, contains(TrendDirection.stable));
      expect(TrendDirection.values, contains(TrendDirection.unknown));
    });
  });
}

/// Minimal fake settings service with empty API key — forces
/// PriceForecastService to use local regression fallback.
class _FakeSettings extends SettingsService {
  _FakeSettings() : super(_FakeBox());

  @override
  String get openRouterApiKey => '';
}

class _FakeBox implements Box {
  @override
  dynamic get(dynamic key, {dynamic defaultValue}) => defaultValue;

  @override
  Future<void> put(dynamic key, dynamic value) async {}

  @override
  noSuchMethod(Invocation invocation) {
    return super.noSuchMethod(invocation);
  }
}
