import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:piggyvault/core/services/gamification/critical_hit_service.dart';

void main() {
  group('CriticalHitService', () {
    test('mage base crit = 25%, roll under → crit', () {
      final svc = CriticalHitService(random: _AlwaysReturns(0.10));
      final result = svc.evaluate(
        playerClass: 'mage',
        hackerCritBoostUnlocked: false,
        baseXpGained: 100,
      );
      expect(result.isCritical, isTrue);
      expect(result.bonusXp, 100); // equal to base
    });

    test('mage roll above threshold → no crit', () {
      final svc = CriticalHitService(random: _AlwaysReturns(0.50));
      final result = svc.evaluate(
        playerClass: 'mage',
        hackerCritBoostUnlocked: false,
        baseXpGained: 100,
      );
      expect(result.isCritical, isFalse);
      expect(result.bonusXp, 0);
    });

    test('non-mage base crit = 10%, roll 0.05 → crit', () {
      final svc = CriticalHitService(random: _AlwaysReturns(0.05));
      final result = svc.evaluate(
        playerClass: 'warrior',
        hackerCritBoostUnlocked: false,
        baseXpGained: 200,
      );
      expect(result.isCritical, isTrue);
      expect(result.bonusXp, 200);
    });

    test('non-mage roll 0.15 → no crit', () {
      final svc = CriticalHitService(random: _AlwaysReturns(0.15));
      final result = svc.evaluate(
        playerClass: 'warrior',
        hackerCritBoostUnlocked: false,
        baseXpGained: 200,
      );
      expect(result.isCritical, isFalse);
    });

    test('hacker_crit_boost adds +10% — warrior with skill rolls 0.15 → crit', () {
      // warrior base = 10%, +10% skill = 20% threshold
      final svc = CriticalHitService(random: _AlwaysReturns(0.15));
      final result = svc.evaluate(
        playerClass: 'warrior',
        hackerCritBoostUnlocked: true,
        baseXpGained: 100,
      );
      expect(result.isCritical, isTrue);
    });

    test('hacker_crit_boost still rolls above 20% → no crit', () {
      final svc = CriticalHitService(random: _AlwaysReturns(0.25));
      final result = svc.evaluate(
        playerClass: 'warrior',
        hackerCritBoostUnlocked: true,
        baseXpGained: 100,
      );
      expect(result.isCritical, isFalse);
    });

    test('null playerClass → 10% base (treated as non-mage)', () {
      final svc = CriticalHitService(random: _AlwaysReturns(0.05));
      final result = svc.evaluate(
        playerClass: null,
        hackerCritBoostUnlocked: false,
        baseXpGained: 100,
      );
      expect(result.isCritical, isTrue);
    });
  });
}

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
