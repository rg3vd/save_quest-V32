import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:piggyvault/core/services/gamification/lootbox_service.dart';

void main() {
  group('LootboxService', () {
    test('roll < 0.05 → rare lootbox', () {
      // Use a stubbed Random that always returns 0.0.
      final service = LootboxService(random: _AlwaysReturns(0.0));
      final result = service.evaluate(earnedAt: DateTime(2026, 7, 10));
      expect(result.dropped, isTrue);
      expect(result.lootbox!.rarity, 'rare');
      expect(result.lootbox!.isOpened, false);
    });

    test('0.05 <= roll < 0.25 → common lootbox', () {
      final service = LootboxService(random: _AlwaysReturns(0.10));
      final result = service.evaluate(earnedAt: DateTime(2026, 7, 10));
      expect(result.dropped, isTrue);
      expect(result.lootbox!.rarity, 'common');
    });

    test('roll >= 0.25 → no drop', () {
      final service = LootboxService(random: _AlwaysReturns(0.99));
      final result = service.evaluate(earnedAt: DateTime(2026, 7, 10));
      expect(result.dropped, isFalse);
      expect(result.lootbox, isNull);
    });

    test('boundary: roll exactly 0.05 → common (not rare)', () {
      // < 0.05 is rare, so 0.05 should fall into the common bucket.
      final service = LootboxService(random: _AlwaysReturns(0.05));
      final result = service.evaluate(earnedAt: DateTime(2026, 7, 10));
      expect(result.dropped, isTrue);
      expect(result.lootbox!.rarity, 'common');
    });

    test('boundary: roll exactly 0.25 → no drop', () {
      final service = LootboxService(random: _AlwaysReturns(0.25));
      final result = service.evaluate(earnedAt: DateTime(2026, 7, 10));
      expect(result.dropped, isFalse);
    });

    test('earnedAt propagates to the lootbox entity', () {
      final ts = DateTime(2026, 7, 10, 14, 30);
      final service = LootboxService(random: _AlwaysReturns(0.0));
      final result = service.evaluate(earnedAt: ts);
      expect(result.lootbox!.earnedAt, ts);
    });

    test('each drop gets a unique UUID v4 id', () {
      final service = LootboxService(random: _AlwaysReturns(0.0));
      final r1 = service.evaluate(earnedAt: DateTime.now());
      final r2 = service.evaluate(earnedAt: DateTime.now());
      expect(r1.lootbox!.id, isNot(equals(r2.lootbox!.id)));
      expect(r1.lootbox!.id.length, 36); // UUID v4 string length
    });
  });
}

/// Stub [Random] that always returns the configured value from
/// `nextDouble()`. Used to drive LootboxService deterministically.
/// Uses `implements` rather than `extends` because `math.Random` only
/// exposes factory constructors.
class _AlwaysReturns implements math.Random {
  final double _value;
  _AlwaysReturns(this._value);
  @override
  double nextDouble() => _value;
  @override
  bool nextBool() => _value >= 0.5;
  @override
  int nextInt(int max) => (_value * max).floor();
}
