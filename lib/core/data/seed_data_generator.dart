/// F16 — Seed Data Generator for Gaming Goals.
///
/// Creates 8 pre-configured savings goals for gaming hardware.
/// NO URLs, NO scraping — just goal names + target amounts.
///
/// Idempotency: checks for existing seed goals by ID prefix
/// ('seed_') before inserting. Safe to call multiple times.
///
/// Integration: after creating goals, optionally seeds an initial
/// PriceHistory entry for each (targetPrice = currentMarketPrice)
/// so PriceForecastService has a starting data point.
library;

import 'package:uuid/uuid.dart';
import '../../data/database.dart';

/// Definition of a single seed goal.
class SeedGoal {
  /// Stable ID prefix for idempotency check.
  /// Final ID: 'seed_ps5_slim_digital' etc.
  final String id;

  /// Ukrainian name.
  final String nameUa;

  /// English name.
  final String nameEn;

  /// Emoji for visual flair.
  final String emoji;

  /// Target amount in DISPLAY units (UAH). Converted to kopecks.
  final double targetUah;

  /// Accent color hex.
  final String accentColor;

  /// Category for grouping (used by PriceForecastService).
  final String category;

  /// Current approximate market price in UAH (for PriceHistory seed).
  final double currentMarketPriceUah;

  const SeedGoal({
    required this.id,
    required this.nameUa,
    required this.nameEn,
    required this.emoji,
    required this.targetUah,
    required this.accentColor,
    required this.category,
    required this.currentMarketPriceUah,
  });

  /// Convert target to kopecks.
  int get targetCents => (targetUah * 100).round();

  /// Convert market price to kopecks.
  int get marketPriceCents => (currentMarketPriceUah * 100).round();
}

/// All 8 gaming seed goals.
const List<SeedGoal> gamingSeedGoals = [
  SeedGoal(
    id: 'seed_ps5_slim_digital',
    nameUa: 'PS5 Slim Digital',
    nameEn: 'PS5 Slim Digital',
    emoji: '🎮',
    targetUah: 18000,
    accentColor: '#6366F1',
    category: 'console',
    currentMarketPriceUah: 18000,
  ),
  SeedGoal(
    id: 'seed_ps5_slim_disc',
    nameUa: 'PS5 Slim Disc',
    nameEn: 'PS5 Slim Disc',
    emoji: '🕹️',
    targetUah: 22000,
    accentColor: '#8B5CF6',
    category: 'console',
    currentMarketPriceUah: 22000,
  ),
  SeedGoal(
    id: 'seed_dualsense',
    nameUa: 'DualSense Controller',
    nameEn: 'DualSense Controller',
    emoji: '🎮',
    targetUah: 2500,
    accentColor: '#10B981',
    category: 'accessory',
    currentMarketPriceUah: 2500,
  ),
  SeedGoal(
    id: 'seed_pulse_elite',
    nameUa: 'Pulse Elite Headset',
    nameEn: 'Pulse Elite Headset',
    emoji: '🎧',
    targetUah: 4500,
    accentColor: '#F59E0B',
    category: 'accessory',
    currentMarketPriceUah: 4500,
  ),
  SeedGoal(
    id: 'seed_ps_portal',
    nameUa: 'PlayStation Portal',
    nameEn: 'PlayStation Portal',
    emoji: '📱',
    targetUah: 12000,
    accentColor: '#EC4899',
    category: 'console',
    currentMarketPriceUah: 12000,
  ),
  SeedGoal(
    id: 'seed_samsung_990pro',
    nameUa: 'Samsung 990 Pro 2TB',
    nameEn: 'Samsung 990 Pro 2TB',
    emoji: '💾',
    targetUah: 6500,
    accentColor: '#3B82F6',
    category: 'storage',
    currentMarketPriceUah: 6500,
  ),
  SeedGoal(
    id: 'seed_monitor_1440p',
    nameUa: 'Монітор 1440p 144Hz',
    nameEn: 'Monitor 1440p 144Hz',
    emoji: '🖥️',
    targetUah: 12000,
    accentColor: '#06B6D4',
    category: 'monitor',
    currentMarketPriceUah: 12000,
  ),
  SeedGoal(
    id: 'seed_monitor_4k',
    nameUa: 'Монітор 4K 60Hz',
    nameEn: 'Monitor 4K 60Hz',
    emoji: '🖥️',
    targetUah: 18000,
    accentColor: '#8B5CF6',
    category: 'monitor',
    currentMarketPriceUah: 18000,
  ),
];

/// Result of seed generation.
class SeedGenerationResult {
  /// IDs of goals that were created (new).
  final List<String> createdIds;

  /// IDs of goals that already existed (skipped).
  final List<String> skippedIds;

  const SeedGenerationResult({
    required this.createdIds,
    required this.skippedIds,
  });

  /// Total goals processed.
  int get totalProcessed => createdIds.length + skippedIds.length;

  /// Whether any new goals were created.
  bool get hasCreated => createdIds.isNotEmpty;
}

/// Generates seed goals in the Drift database.
///
/// Pure data class — takes [AppDatabase] as dependency, no Riverpod.
/// The UseCase wraps this with Riverpod provider.
class SeedDataGenerator {
  final AppDatabase _db;
  final Uuid _uuid;

  SeedDataGenerator(this._db, {Uuid? uuid})
      : _uuid = uuid ?? const Uuid();

  /// Generate all gaming seed goals.
  ///
  /// [selectedIds] — if provided, only create goals whose [SeedGoal.id]
  /// is in this list. If null/empty, create ALL 8.
  ///
  /// [seedPriceHistory] — if true, also insert a PriceHistory entry
  /// for each created goal (market price as starting point).
  ///
  /// Idempotent: goals with matching IDs are skipped.
  Future<SeedGenerationResult> generateGamingGoals({
    Set<String>? selectedIds,
    bool seedPriceHistory = true,
  }) async {
    final existingGoals = await _db.getAllGoals();
    final existingIds = existingGoals.map((g) => g.id).toSet();

    final createdIds = <String>[];
    final skippedIds = <String>[];
    final now = DateTime.now();

    for (final seed in gamingSeedGoals) {
      // Filter by selection if provided.
      if (selectedIds != null && selectedIds.isNotEmpty) {
        if (!selectedIds.contains(seed.id)) continue;
      }

      // Idempotency: skip if already exists.
      if (existingIds.contains(seed.id)) {
        skippedIds.add(seed.id);
        continue;
      }

      // Create the goal.
      await _db.insertGoal(Goal(
        id: seed.id,
        name: seed.nameUa,
        targetAmount: seed.targetCents,
        currentAmount: 0,
        currency: '₴',
        accentColor: seed.accentColor,
        createdAt: now,
        updatedAt: now,
        isSynced: false,
        serverVersion: 0,
      ));

      createdIds.add(seed.id);

      // Seed initial PriceHistory entry.
      if (seedPriceHistory) {
        await _db.insertPriceHistory(PriceHistoryData(
          id: 'seed_price_${seed.id}',
          goalId: seed.id,
          priceCents: seed.marketPriceCents,
          storeName: 'Ринкова ціна',
          url: null, // NO URL — no scraping
          recordedAt: now,
          createdAt: now,
          updatedAt: now,
          isSynced: false,
          serverVersion: 0,
        ));
      }
    }

    return SeedGenerationResult(
      createdIds: createdIds,
      skippedIds: skippedIds,
    );
  }

  /// Check if any seed goals already exist.
  Future<bool> hasSeedGoals() async {
    final goals = await _db.getAllGoals();
    final seedIds = gamingSeedGoals.map((g) => g.id).toSet();
    return goals.any((g) => seedIds.contains(g.id));
  }

  /// Delete all seed goals (for "reset demo data" in settings).
  Future<void> deleteAllSeedGoals() async {
    for (final seed in gamingSeedGoals) {
      await _db.customStatement(
        'DELETE FROM goals WHERE id = ?',
        [seed.id],
      );
    }
  }
}
