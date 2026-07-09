import 'package:flutter_test/flutter_test.dart';
import 'package:piggyvault/core/services/gamification/level_service.dart';
import 'package:piggyvault/core/services/gamification/xp_service.dart';

void main() {
  group('LevelService.compute', () {
    final svc = LevelService(const XpService());

    test('XP below threshold → no level up', () {
      // Level 1 requires 1000 XP. 500 XP → still level 1.
      final result = svc.compute(currentLevel: 1, totalXp: 500);
      expect(result.newLevel, 1);
      expect(result.leveledUp, isFalse);
      expect(result.levelUps, 0);
    });

    test('XP exactly at threshold → level up once', () {
      final result = svc.compute(currentLevel: 1, totalXp: 1000);
      expect(result.newLevel, 2);
      expect(result.leveledUp, isTrue);
      expect(result.levelUps, 1);
    });

    test('XP carries across multiple levels', () {
      // Level 1 = 1000, Level 2 = ~2828 → 4000 XP gets us to level 3.
      // Level 3 = ~5196, so 4000 is between 2 and 3.
      final result = svc.compute(currentLevel: 1, totalXp: 4000);
      expect(result.newLevel, 3);
      expect(result.levelUps, 2);
    });

    test('level 10 → 11 transition', () {
      // Level 10 = 31622, Level 11 = ~36481
      final result = svc.compute(currentLevel: 10, totalXp: 31622);
      expect(result.newLevel, 11);
      expect(result.levelUps, 1);
    });

    test('huge XP spike triggers multiple level-ups', () {
      final result = svc.compute(currentLevel: 1, totalXp: 100000);
      expect(result.leveledUp, isTrue);
      expect(result.levelUps, greaterThan(5));
    });
  });
}
