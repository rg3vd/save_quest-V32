import 'package:flutter_test/flutter_test.dart';
import 'package:piggyvault/core/services/gamification/xp_service.dart';

void main() {
  group('XpService', () {
    const service = XpService();

    group('xpRequiredForLevel', () {
      test('level 1 → 1000', () {
        expect(service.xpRequiredForLevel(1), 1000);
      });

      test('level 2 → 1000 * 2^1.5 ≈ 2828', () {
        expect(service.xpRequiredForLevel(2), closeTo(2828, 1));
      });

      test('level 10 → 1000 * 10^1.5 = 31622', () {
        expect(service.xpRequiredForLevel(10), 31622);
      });

      test('monotonically increasing', () {
        int prev = 0;
        for (int lvl = 1; lvl <= 20; lvl++) {
          final req = service.xpRequiredForLevel(lvl);
          expect(req, greaterThan(prev));
          prev = req;
        }
      });
    });

    group('calculateStreakMultiplier', () {
      test('streak 0-2 → 1.0', () {
        expect(service.calculateStreakMultiplier(0), 1.0);
        expect(service.calculateStreakMultiplier(1), 1.0);
        expect(service.calculateStreakMultiplier(2), 1.0);
      });
      test('streak 3-6 → 1.1', () {
        for (int s = 3; s <= 6; s++) {
          expect(service.calculateStreakMultiplier(s), 1.1);
        }
      });
      test('streak 7-13 → 1.2', () {
        for (int s = 7; s <= 13; s++) {
          expect(service.calculateStreakMultiplier(s), 1.2);
        }
      });
      test('streak 14-29 → 1.3', () {
        for (int s = 14; s <= 29; s++) {
          expect(service.calculateStreakMultiplier(s), 1.3);
        }
      });
      test('streak 30+ → 1.5', () {
        expect(service.calculateStreakMultiplier(30), 1.5);
        expect(service.calculateStreakMultiplier(100), 1.5);
      });
    });

    group('calculateXpGained', () {
      test('base amount with default multiplier', () {
        expect(
          service.calculateXpGained(
              baseAmount: 100, multiplier: 1.0),
          100,
        );
      });

      test('multiplier applies', () {
        expect(
          service.calculateXpGained(
              baseAmount: 100, multiplier: 1.5),
          150,
        );
      });

      test('warrior class → +10%', () {
        expect(
          service.calculateXpGained(
              baseAmount: 100, multiplier: 1.0, playerClass: 'warrior'),
          110,
        );
      });

      test('rogue class → +25 flat', () {
        expect(
          service.calculateXpGained(
              baseAmount: 100, multiplier: 1.0, playerClass: 'rogue'),
          125,
        );
      });

      test('magnate_xp_boost skill → +5% (multiplicative with class)', () {
        // warrior + skill: 100 * 1.10 * 1.05 = 115 (truncated)
        expect(
          service.calculateXpGained(
            baseAmount: 100,
            multiplier: 1.0,
            playerClass: 'warrior',
            hasXpBoostSkill: true,
          ),
          115,
        );
      });
    });

    group('Static facade', () {
      test('const instance matches named instance', () {
        const a = XpService();
        const b = XpService();
        expect(a.xpRequiredForLevel(5), b.xpRequiredForLevel(5));
        expect(a.calculateStreakMultiplier(7), b.calculateStreakMultiplier(7));
        expect(
          a.calculateXpGained(
              baseAmount: 100, multiplier: 1.5, playerClass: 'mage'),
          b.calculateXpGained(
              baseAmount: 100, multiplier: 1.5, playerClass: 'mage'),
        );
      });
    });
  });
}
