/// Level-up calculation — extracted from SavingsNotifier (Phase 1 refactor).
///
/// Pure function over the XP curve. No DB access. The XP curve itself lives
/// in [XpService] and is consulted here.
library;

import 'xp_service.dart';

class LevelUpResult {
  final int newLevel;
  final bool leveledUp;
  final int levelUps;
  const LevelUpResult({
    required this.newLevel,
    required this.leveledUp,
    required this.levelUps,
  });
}

class LevelService {
  final XpService _xpService;

  LevelService(this._xpService);

  /// Walk the XP curve starting from [currentLevel] until [totalXp] no longer
  /// exceeds the threshold. Returns the resulting level plus the count of
  /// level-ups (used elsewhere to grant freeze tokens / skill points).
  ///
  /// Mirrors SavingsNotifier lines 173-184 verbatim.
  LevelUpResult compute({
    required int currentLevel,
    required int totalXp,
  }) {
    int level = currentLevel;
    bool leveledUp = false;
    while (totalXp >= _xpService.xpRequiredForLevel(level)) {
      level++;
      leveledUp = true;
    }
    return LevelUpResult(
      newLevel: level,
      leveledUp: leveledUp,
      levelUps: level - currentLevel,
    );
  }
}
