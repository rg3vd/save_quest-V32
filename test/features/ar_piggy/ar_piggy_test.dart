/// Batch 14 — AR Piggy Bank tests.
///
/// Tests pure functions (selectRenderer) + StubArPiggyRenderer.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:piggyvault/features/ar_piggy/domain/ar_piggy_renderer.dart';

void main() {
  group('selectRenderer — pure function', () {
    test('AR available → returns ar', () {
      final type = selectRenderer(
        arAvailability: ArAvailability.available,
        lottieAvailable: true,
      );
      expect(type, RendererType.ar);
    });

    test('AR not supported + Lottie available → returns lottie', () {
      final type = selectRenderer(
        arAvailability: ArAvailability.notSupported,
        lottieAvailable: true,
      );
      expect(type, RendererType.lottie);
    });

    test('AR needs install + Lottie available → returns lottie', () {
      final type = selectRenderer(
        arAvailability: ArAvailability.needsInstall,
        lottieAvailable: true,
      );
      expect(type, RendererType.lottie);
    });

    test('AR disabled + Lottie available → returns lottie', () {
      final type = selectRenderer(
        arAvailability: ArAvailability.disabled,
        lottieAvailable: true,
      );
      expect(type, RendererType.lottie);
    });

    test('AR unavailable + Lottie unavailable → returns staticImage', () {
      final type = selectRenderer(
        arAvailability: ArAvailability.notSupported,
        lottieAvailable: false,
      );
      expect(type, RendererType.staticImage);
    });

    test('AR available + Lottie unavailable → still returns ar', () {
      final type = selectRenderer(
        arAvailability: ArAvailability.available,
        lottieAvailable: false,
      );
      expect(type, RendererType.ar);
    });
  });

  group('ArPiggyState — data class', () {
    test('initial state has 0 progress', () {
      expect(ArPiggyState.initial.fillProgress, 0);
      expect(ArPiggyState.initial.coinsToDrop, 0);
      expect(ArPiggyState.initial.level, 1);
      expect(ArPiggyState.initial.isCelebrating, isFalse);
    });

    test('copyWith updates only specified fields', () {
      const original = ArPiggyState(fillProgress: 0.5, level: 3);
      final updated = original.copyWith(coinsToDrop: 5);
      expect(updated.fillProgress, 0.5);
      expect(updated.level, 3);
      expect(updated.coinsToDrop, 5);
    });

    test('copyWith can set celebration', () {
      const original = ArPiggyState(fillProgress: 1.0);
      final updated = original.copyWith(isCelebrating: true);
      expect(updated.isCelebrating, isTrue);
    });
  });

  group('StubArPiggyRenderer', () {
    late StubArPiggyRenderer renderer;

    setUp(() {
      renderer = StubArPiggyRenderer();
    });

    test('checkAvailability returns available by default', () async {
      expect(await renderer.checkAvailability(), ArAvailability.available);
    });

    test('setAvailability changes result', () async {
      renderer.setAvailability(ArAvailability.notSupported);
      expect(await renderer.checkAvailability(), ArAvailability.notSupported);
    });

    test('init returns true when available', () async {
      final result = await renderer.init();
      expect(result, isTrue);
      expect(renderer.wasInitialized, isTrue);
    });

    test('init returns false when not supported', () async {
      renderer.setAvailability(ArAvailability.notSupported);
      final result = await renderer.init();
      expect(result, isFalse);
    });

    test('render stores last state', () {
      const state = ArPiggyState(fillProgress: 0.7, level: 5);
      renderer.render(state);
      expect(renderer.lastRenderedState, isNotNull);
      expect(renderer.lastRenderedState!.fillProgress, 0.7);
      expect(renderer.lastRenderedState!.level, 5);
    });

    test('dropCoins increments call count', () {
      renderer.dropCoins(3);
      renderer.dropCoins(5);
      expect(renderer.dropCoinsCallCount, 2);
    });

    test('celebrate increments call count', () {
      renderer.celebrate();
      renderer.celebrate();
      renderer.celebrate();
      expect(renderer.celebrateCallCount, 3);
    });

    test('dispose clears initialized state', () async {
      await renderer.init();
      expect(renderer.wasInitialized, isTrue);
      await renderer.dispose();
      expect(renderer.wasInitialized, isFalse);
    });
  });

  group('ArAvailability enum', () {
    test('has 4 values', () {
      expect(ArAvailability.values.length, 4);
      expect(ArAvailability.values, contains(ArAvailability.available));
      expect(ArAvailability.values, contains(ArAvailability.notSupported));
      expect(ArAvailability.values, contains(ArAvailability.needsInstall));
      expect(ArAvailability.values, contains(ArAvailability.disabled));
    });
  });

  group('RendererType enum', () {
    test('has 3 values', () {
      expect(RendererType.values.length, 3);
      expect(RendererType.values, contains(RendererType.ar));
      expect(RendererType.values, contains(RendererType.lottie));
      expect(RendererType.values, contains(RendererType.staticImage));
    });
  });
}
