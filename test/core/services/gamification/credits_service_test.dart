import 'package:flutter_test/flutter_test.dart';
import 'package:piggyvault/core/models/avatar_config.dart';
import 'package:piggyvault/core/services/gamification/credits_service.dart';
import 'package:piggyvault/core/providers/events_notifier.dart';
import 'package:piggyvault/features/gamification/models/reward_model.dart';

void main() {
  const svc = CreditsService();

  group('CreditsService.compute', () {
    test('10000 cents (100 UAH) → 10 credits (no event)', () {
      expect(svc.compute(totalCents: 10000, activeEvent: null), 10);
    });

    test('5000 cents (50 UAH) → 5 credits (integer division)', () {
      expect(svc.compute(totalCents: 5000, activeEvent: null), 5);
    });

    test('1500 cents (15 UAH) → 1 credit (floor)', () {
      // 1500 ~/ 1000 = 1
      expect(svc.compute(totalCents: 1500, activeEvent: null), 1);
    });

    test('999 cents → 0 credits', () {
      expect(svc.compute(totalCents: 999, activeEvent: null), 0);
    });

    test('event doubles credits when active', () {
      final event = CyberEvent(
        id: 'test',
        title: 'Test',
        description: '',
        creditsMultiplier: 2.0,
        expiresAt: DateTime.now().add(const Duration(hours: 1)),
      );
      expect(svc.compute(totalCents: 10000, activeEvent: event), 20);
    });

    test('expired event does NOT apply multiplier', () {
      final event = CyberEvent(
        id: 'test',
        title: 'Test',
        description: '',
        creditsMultiplier: 2.0,
        expiresAt: DateTime.now().subtract(const Duration(hours: 1)),
      );
      expect(svc.compute(totalCents: 10000, activeEvent: event), 10);
    });
  });

  group('CreditsService.applyCreditsAndBadges', () {
    test('adds credits to existing config', () {
      final existing = const AvatarConfig(credits: 50);
      final updated = svc.applyCreditsAndBadges(
        existing: existing,
        earnedCredits: 30,
        newlyUnlockedRewards: const [],
      );
      expect(updated.credits, 80);
    });

    test('appends new badge IDs', () {
      final existing = const AvatarConfig(badges: ['existing_badge']);
      final newRewards = [
        const Reward(
          id: 'badge_1',
          titleUa: '', titleEn: '', descriptionUa: '', descriptionEn: '',
          icon: '', type: RewardType.badge,
        ),
        const Reward(
          id: 'badge_2',
          titleUa: '', titleEn: '', descriptionUa: '', descriptionEn: '',
          icon: '', type: RewardType.badge,
        ),
      ];
      final updated = svc.applyCreditsAndBadges(
        existing: existing,
        earnedCredits: 0,
        newlyUnlockedRewards: newRewards,
      );
      expect(updated.badges, ['existing_badge', 'badge_1', 'badge_2']);
    });

    test('does NOT duplicate already-present badges', () {
      final existing = const AvatarConfig(badges: ['badge_1']);
      final newRewards = [
        const Reward(
          id: 'badge_1',
          titleUa: '', titleEn: '', descriptionUa: '', descriptionEn: '',
          icon: '', type: RewardType.badge,
        ),
        const Reward(
          id: 'badge_2',
          titleUa: '', titleEn: '', descriptionUa: '', descriptionEn: '',
          icon: '', type: RewardType.badge,
        ),
      ];
      final updated = svc.applyCreditsAndBadges(
        existing: existing,
        earnedCredits: 0,
        newlyUnlockedRewards: newRewards,
      );
      expect(updated.badges, ['badge_1', 'badge_2']);
    });

    test('ignores achievement-type rewards (only adds badges)', () {
      final existing = const AvatarConfig();
      final newRewards = [
        const Reward(
          id: 'ach_1',
          titleUa: '', titleEn: '', descriptionUa: '', descriptionEn: '',
          icon: '', type: RewardType.achievement,
        ),
      ];
      final updated = svc.applyCreditsAndBadges(
        existing: existing,
        earnedCredits: 0,
        newlyUnlockedRewards: newRewards,
      );
      expect(updated.badges, isEmpty);
    });
  });
}
