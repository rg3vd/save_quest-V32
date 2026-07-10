/// Phase 4 — Drift entity ↔ SyncDocument serialization.
///
/// Bridges the gap between Drift data classes (which have table-specific
/// typed columns) and the opaque `Map<String, dynamic>` payload of
/// [SyncDocument]. The serializer knows how to convert each syncable
/// table row to/from JSON.
///
/// Design:
///   - One method per table (type-safe, no reflection).
///   - JSON keys use snake_case to match Drift's default serialization.
///   - The four sync fields (created_at, updated_at, is_synced,
///     server_version) are included in the payload so the remote
///     backend can audit them, but the conflict resolver uses only
///     the [SyncDocument] envelope's fields for decisions.
///   - Soft-delete: `is_deleted` for Deposits (legacy column);
///     `deleted_at` is added to the payload when pushing a deleted row.
library;

import '../../data/database.dart';
import 'sync_adapter.dart';

/// Serializes Drift rows to/from [SyncDocument] payloads.
///
/// One instance per collection. Constructed by [SyncQueueService] for
/// each table it syncs.
abstract class EntitySerializer<T> {
  /// Collection name (e.g. 'goals', 'deposits').
  String get collection;

  /// Convert a Drift row to a [SyncDocument] ready for push.
  ///
  /// [deletedAt] is non-null when pushing a soft-delete.
  SyncDocument toDocument(T row, {DateTime? deletedAt});

  /// Convert a [SyncDocument]'s payload back to a Drift row.
  ///
  /// The caller is responsible for inserting the row via Drift — this
  /// method only reconstructs the typed data class.
  T fromDocument(SyncDocument doc);
}

/// Serializer for [Goal] rows.
class GoalSerializer extends EntitySerializer<Goal> {
  @override
  String get collection => 'goals';

  @override
  SyncDocument toDocument(Goal row, {DateTime? deletedAt}) {
    return SyncDocument(
      id: row.id,
      collection: collection,
      serverVersion: row.serverVersion,
      updatedAt: row.updatedAt ?? row.createdAt,
      deletedAt: deletedAt,
      data: {
        'id': row.id,
        'name': row.name,
        'target_amount': row.targetAmount,
        'current_amount': row.currentAmount,
        'currency': row.currency,
        'accent_color': row.accentColor,
        'created_at': row.createdAt.toIso8601String(),
        'updated_at': row.updatedAt?.toIso8601String(),
        'is_synced': row.isSynced,
        'server_version': row.serverVersion,
        if (deletedAt != null) 'deleted_at': deletedAt.toIso8601String(),
      },
    );
  }

  @override
  Goal fromDocument(SyncDocument doc) {
    final d = doc.data;
    return Goal(
      id: d['id'] as String,
      name: d['name'] as String,
      targetAmount: d['target_amount'] as int,
      currentAmount: d['current_amount'] as int,
      currency: d['currency'] as String,
      accentColor: d['accent_color'] as String,
      createdAt: DateTime.parse(d['created_at'] as String),
      updatedAt: d['updated_at'] != null
          ? DateTime.parse(d['updated_at'] as String)
          : null,
      isSynced: (d['is_synced'] as bool?) ?? false,
      serverVersion: (d['server_version'] as int?) ?? 0,
    );
  }
}

/// Serializer for [Deposit] rows. Includes `is_deleted` for soft-deletes.
class DepositSerializer extends EntitySerializer<Deposit> {
  @override
  String get collection => 'deposits';

  @override
  SyncDocument toDocument(Deposit row, {DateTime? deletedAt}) {
    return SyncDocument(
      id: row.id,
      collection: collection,
      serverVersion: row.serverVersion,
      updatedAt: row.updatedAt ?? row.createdAt,
      deletedAt: deletedAt ?? (row.isDeleted ? row.updatedAt : null),
      data: {
        'id': row.id,
        'amount': row.amount,
        'goal_a_amount': row.goalAAmount,
        'goal_b_amount': row.goalBAmount,
        'note': row.note,
        'created_at': row.createdAt.toIso8601String(),
        'is_deleted': row.isDeleted,
        'updated_at': row.updatedAt?.toIso8601String(),
        'is_synced': row.isSynced,
        'server_version': row.serverVersion,
        if (deletedAt != null) 'deleted_at': deletedAt.toIso8601String(),
      },
    );
  }

  @override
  Deposit fromDocument(SyncDocument doc) {
    final d = doc.data;
    return Deposit(
      id: d['id'] as String,
      amount: d['amount'] as int,
      goalAAmount: d['goal_a_amount'] as int?,
      goalBAmount: d['goal_b_amount'] as int?,
      note: d['note'] as String?,
      createdAt: DateTime.parse(d['created_at'] as String),
      isDeleted: (d['is_deleted'] as bool?) ?? false,
      updatedAt: d['updated_at'] != null
          ? DateTime.parse(d['updated_at'] as String)
          : null,
      isSynced: (d['is_synced'] as bool?) ?? false,
      serverVersion: (d['server_version'] as int?) ?? 0,
    );
  }
}

/// Serializer for [DepositAllocation] rows.
class DepositAllocationSerializer
    extends EntitySerializer<DepositAllocation> {
  @override
  String get collection => 'deposit_allocations';

  @override
  SyncDocument toDocument(DepositAllocation row, {DateTime? deletedAt}) {
    return SyncDocument(
      id: row.id,
      collection: collection,
      serverVersion: row.serverVersion,
      updatedAt: row.updatedAt ?? row.createdAt,
      deletedAt: deletedAt,
      data: {
        'id': row.id,
        'deposit_id': row.depositId,
        'goal_id': row.goalId,
        'amount': row.amount,
        'created_at': row.createdAt.toIso8601String(),
        'updated_at': row.updatedAt?.toIso8601String(),
        'is_synced': row.isSynced,
        'server_version': row.serverVersion,
        if (deletedAt != null) 'deleted_at': deletedAt.toIso8601String(),
      },
    );
  }

  @override
  DepositAllocation fromDocument(SyncDocument doc) {
    final d = doc.data;
    return DepositAllocation(
      id: d['id'] as String,
      depositId: d['deposit_id'] as String,
      goalId: d['goal_id'] as String,
      amount: d['amount'] as int,
      createdAt: DateTime.parse(d['created_at'] as String),
      updatedAt: d['updated_at'] != null
          ? DateTime.parse(d['updated_at'] as String)
          : null,
      isSynced: (d['is_synced'] as bool?) ?? false,
      serverVersion: (d['server_version'] as int?) ?? 0,
    );
  }
}

/// Serializer for [UserProfile] rows.
class UserProfileSerializer extends EntitySerializer<UserProfile> {
  @override
  String get collection => 'user_profiles';

  @override
  SyncDocument toDocument(UserProfile row, {DateTime? deletedAt}) {
    return SyncDocument(
      id: row.id,
      collection: collection,
      serverVersion: row.serverVersion,
      updatedAt: row.updatedAt ?? row.createdAt ?? DateTime.now(),
      deletedAt: deletedAt,
      data: {
        'id': row.id,
        'xp': row.xp,
        'level': row.level,
        'streak_count': row.streakCount,
        'max_streak': row.maxStreak,
        'freeze_tokens': row.freezeTokens,
        'last_deposit_date': row.lastDepositDate?.toIso8601String(),
        'skill_points': row.skillPoints,
        'player_class': row.playerClass,
        'current_theme': row.currentTheme,
        'avatar_config': row.avatarConfig,
        'penalty_balance': row.penaltyBalance,
        'hacker_xp': row.hackerXp,
        'magnate_xp': row.magnateXp,
        'resilience_xp': row.resilienceXp,
        'last_bonus_claim_date': row.lastBonusClaimDate?.toIso8601String(),
        'bonus_streak': row.bonusStreak,
        'crystals_balance': row.crystalsBalance,
        'created_at': row.createdAt?.toIso8601String(),
        'updated_at': row.updatedAt?.toIso8601String(),
        'is_synced': row.isSynced,
        'server_version': row.serverVersion,
        if (deletedAt != null) 'deleted_at': deletedAt.toIso8601String(),
      },
    );
  }

  @override
  UserProfile fromDocument(SyncDocument doc) {
    final d = doc.data;
    return UserProfile(
      id: d['id'] as String,
      xp: d['xp'] as int? ?? 0,
      level: d['level'] as int? ?? 1,
      streakCount: d['streak_count'] as int? ?? 0,
      maxStreak: d['max_streak'] as int? ?? 0,
      freezeTokens: d['freeze_tokens'] as int? ?? 0,
      lastDepositDate: _parseOpt(d['last_deposit_date']),
      skillPoints: d['skill_points'] as int? ?? 0,
      playerClass: d['player_class'] as String?,
      currentTheme: d['current_theme'] as String? ?? 'default',
      avatarConfig: d['avatar_config'] as String?,
      penaltyBalance: d['penalty_balance'] as int? ?? 0,
      hackerXp: d['hacker_xp'] as int? ?? 0,
      magnateXp: d['magnate_xp'] as int? ?? 0,
      resilienceXp: d['resilience_xp'] as int? ?? 0,
      lastBonusClaimDate: _parseOpt(d['last_bonus_claim_date']),
      bonusStreak: d['bonus_streak'] as int? ?? 0,
      crystalsBalance: d['crystals_balance'] as int? ?? 0,
      createdAt: _parseOpt(d['created_at']),
      updatedAt: _parseOpt(d['updated_at']),
      isSynced: (d['is_synced'] as bool?) ?? false,
      serverVersion: (d['server_version'] as int?) ?? 0,
    );
  }

  static DateTime? _parseOpt(dynamic v) {
    if (v == null) return null;
    if (v is String) return DateTime.parse(v);
    return null;
  }
}

/// Registry of all serializers, keyed by collection name.
/// Used by [SyncQueueService] to look up the right serializer for
/// each table.
class SerializerRegistry {
  final Map<String, EntitySerializer> _byCollection = {};

  SerializerRegistry() {
    register(GoalSerializer());
    register(DepositSerializer());
    register(DepositAllocationSerializer());
    register(UserProfileSerializer());
  }

  void register(EntitySerializer s) {
    _byCollection[s.collection] = s;
  }

  EntitySerializer? forCollection(String collection) =>
      _byCollection[collection];

  /// All registered collection names.
  Set<String> get collections => _byCollection.keys.toSet();
}
