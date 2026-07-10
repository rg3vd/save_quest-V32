import 'package:flutter_test/flutter_test.dart';
import 'package:piggyvault/core/services/gamification/skill_xp_service.dart';

void main() {
  const svc = SkillXpService();

  group('SkillXpService.compute — Hacker XP', () {
    test('standard context → 0 hacker XP', () {
      final r = svc.compute(
        totalCents: 50000,
        context: SkillXpContext.standard,
        newStreak: 1,
      );
      expect(r.hackerXp, 0);
    });

    test('cli context → +150 hacker XP', () {
      final r = svc.compute(
        totalCents: 5000,
        context: SkillXpContext.cli,
        newStreak: 1,
      );
      expect(r.hackerXp, 150);
    });

    test('bounty context → +300 hacker XP', () {
      final r = svc.compute(
        totalCents: 5000,
        context: SkillXpContext.bounty,
        newStreak: 1,
      );
      expect(r.hackerXp, 300);
    });
  });

  group('SkillXpService.compute — Magnate XP', () {
    test('deposit >= 50000 cents (500 UAH) → +250 base + per-5-UAH', () {
      // 50000 cents = 500 UAH → +250 base + (50000 ~/ 500) = 100 from per-UAH
      final r = svc.compute(
        totalCents: 50000,
        context: SkillXpContext.standard,
        newStreak: 1,
      );
      expect(r.magnateXp, 250 + 100);
    });

    test('deposit between 10000 and 49999 → +100 base + per-5-UAH', () {
      // 10000 cents = 100 UAH → +100 base + (10000 ~/ 500) = 20
      final r = svc.compute(
        totalCents: 10000,
        context: SkillXpContext.standard,
        newStreak: 1,
      );
      expect(r.magnateXp, 100 + 20);
    });

    test('small deposit < 10000 → only per-5-UAH', () {
      // 5000 cents = 50 UAH → 0 base + (5000 ~/ 500) = 10
      final r = svc.compute(
        totalCents: 5000,
        context: SkillXpContext.standard,
        newStreak: 1,
      );
      expect(r.magnateXp, 10);
    });

    test('zero deposit → 0 magnate XP', () {
      final r = svc.compute(
        totalCents: 0,
        context: SkillXpContext.standard,
        newStreak: 1,
      );
      expect(r.magnateXp, 0);
    });
  });

  group('SkillXpService.compute — Resilience XP', () {
    test('recovery context → +200', () {
      final r = svc.compute(
        totalCents: 1000,
        context: SkillXpContext.recovery,
        newStreak: 1,
      );
      expect(r.resilienceXp, 200);
    });

    test('streak > 1 and divisible by 7 → +100 weekly bonus', () {
      final r = svc.compute(
        totalCents: 1000,
        context: SkillXpContext.standard,
        newStreak: 7,
      );
      expect(r.resilienceXp, 100);
    });

    test('streak = 14 → +100 (weekly bonus)', () {
      final r = svc.compute(
        totalCents: 1000,
        context: SkillXpContext.standard,
        newStreak: 14,
      );
      expect(r.resilienceXp, 100);
    });

    test('streak = 1 → no weekly bonus (rule requires streak > 1)', () {
      final r = svc.compute(
        totalCents: 1000,
        context: SkillXpContext.standard,
        newStreak: 1,
      );
      expect(r.resilienceXp, 0);
    });

    test('streak >= 30 → +50 passive', () {
      final r = svc.compute(
        totalCents: 1000,
        context: SkillXpContext.standard,
        newStreak: 30,
      );
      // 30 % 7 = 2, no weekly bonus; just the +50
      expect(r.resilienceXp, 50);
    });

    test('streak = 35 → weekly bonus + passive = 150', () {
      // 35 % 7 = 0 → weekly bonus +100
      // 35 >= 30 → +50
      final r = svc.compute(
        totalCents: 1000,
        context: SkillXpContext.standard,
        newStreak: 35,
      );
      expect(r.resilienceXp, 150);
    });

    test('recovery + streak 35 → 200 + 100 + 50 = 350', () {
      final r = svc.compute(
        totalCents: 1000,
        context: SkillXpContext.recovery,
        newStreak: 35,
      );
      expect(r.resilienceXp, 350);
    });
  });

  group('SkillXpService.compute — combined breakdown', () {
    test('bounty + 500 UAH deposit + streak 14', () {
      final r = svc.compute(
        totalCents: 50000,
        context: SkillXpContext.bounty,
        newStreak: 14,
      );
      expect(r.hackerXp, 300);
      expect(r.magnateXp, 250 + 100); // base + per-UAH
      expect(r.resilienceXp, 100); // weekly bonus only (14 < 30)
    });
  });
}
