/// Lootbox drop logic — extracted from SavingsNotifier (Phase 1 refactor).
///
/// Pure decision service: given a random source, decides whether a deposit
/// earns a lootbox and which rarity. Does NOT touch DB — DB persistence is
/// the caller's responsibility (DepositService).
library;

import 'dart:math' as math;
import 'package:uuid/uuid.dart';
import '../../../data/database.dart';

/// Outcome of a lootbox drop evaluation.
class LootboxDropResult {
  final Lootbox? lootbox;
  const LootboxDropResult(this.lootbox);
  bool get dropped => lootbox != null;
}

class LootboxService {
  final math.Random _random;
  final Uuid _uuid;

  /// Default drop rates — kept identical to the legacy inline implementation
  /// in SavingsNotifier (lines 244-258) so behavior is preserved 1:1.
  static const double _rareThreshold = 0.05; // 5% rare
  static const double _commonThreshold = 0.25; // 20% common (cumulative)

  LootboxService({
    math.Random? random,
    Uuid? uuid,
  })  : _random = random ?? math.Random(),
        _uuid = uuid ?? const Uuid();

  /// Evaluate whether this deposit should drop a lootbox.
  ///
  /// Returns a [LootboxDropResult] containing the new lootbox entity
  /// (unsaved) or `null` if no drop occurred. The caller is responsible
  /// for inserting it into the DB inside the deposit transaction.
  LootboxDropResult evaluate({required DateTime earnedAt}) {
    final roll = _random.nextDouble();
    if (roll < _rareThreshold) {
      return LootboxDropResult(Lootbox(
        id: _uuid.v4(),
        rarity: 'rare',
        isOpened: false,
        earnedAt: earnedAt,
        // Phase 3 — sync fields for new records.
        createdAt: earnedAt,
        updatedAt: earnedAt,
        isSynced: false,
        serverVersion: 0,
      ));
    } else if (roll < _commonThreshold) {
      return LootboxDropResult(Lootbox(
        id: _uuid.v4(),
        rarity: 'common',
        isOpened: false,
        earnedAt: earnedAt,
        // Phase 3 — sync fields for new records.
        createdAt: earnedAt,
        updatedAt: earnedAt,
        isSynced: false,
        serverVersion: 0,
      ));
    }
    return const LootboxDropResult(null);
  }
}
