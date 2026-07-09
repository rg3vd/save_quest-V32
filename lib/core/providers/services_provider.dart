/// Riverpod DI providers for all refactored services.
///
/// Each service is exposed as a `Provider<T>` so it can be overridden in
/// tests via `ProviderScope.overrides`. Services are constructed lazily
/// and share a single `AppDatabase` instance via [databaseProvider].
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/providers.dart';
import '../services/gamification/achievement_service.dart';
import '../services/gamification/critical_hit_service.dart';
import '../services/gamification/credits_service.dart';
import '../services/gamification/level_service.dart';
import '../services/gamification/lootbox_service.dart';
import '../services/gamification/skill_xp_service.dart';
import '../services/gamification/streak_service.dart';
import '../services/gamification/xp_service.dart';
import '../services/deposits/deposit_service.dart';

// ----- Pure gamification services -----

final xpServiceProvider = Provider<XpService>((ref) {
  return const XpService();
});

final streakServiceProvider = Provider<StreakService>((ref) {
  return const StreakService();
});

final levelServiceProvider = Provider<LevelService>((ref) {
  return LevelService(ref.watch(xpServiceProvider));
});

final criticalHitServiceProvider = Provider<CriticalHitService>((ref) {
  return CriticalHitService();
});

final skillXpServiceProvider = Provider<SkillXpService>((ref) {
  return const SkillXpService();
});

final creditsServiceProvider = Provider<CreditsService>((ref) {
  return const CreditsService();
});

final lootboxServiceProvider = Provider<LootboxService>((ref) {
  return LootboxService();
});

final achievementServiceProvider = Provider<AchievementService>((ref) {
  return const AchievementService();
});

// ----- Deposit orchestrator -----

/// Real production implementation of [IDepositService]. In tests this is
/// overridden with a mock or a fake implementation.
final depositServiceProvider = Provider<IDepositService>((ref) {
  return DepositService(
    db: ref.watch(databaseProvider),
    streakService: ref.watch(streakServiceProvider),
    xpService: ref.watch(xpServiceProvider),
    criticalHitService: ref.watch(criticalHitServiceProvider),
    levelService: ref.watch(levelServiceProvider),
    skillXpService: ref.watch(skillXpServiceProvider),
    creditsService: ref.watch(creditsServiceProvider),
    lootboxService: ref.watch(lootboxServiceProvider),
    achievementService: ref.watch(achievementServiceProvider),
  );
});
