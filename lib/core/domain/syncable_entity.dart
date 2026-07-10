/// Phase 3 — Cloud Sync Preparation.
///
/// Pure-Dart contract for any entity that can be synchronized with a
/// remote backend. Domain entities implement this interface so the
/// sync engine (Phase 4) can treat all tables uniformly without
/// knowing about Drift or Firebase.
///
/// Design rules:
///   - No imports from `drift`, `cloud_firestore`, or any persistence
///     layer. Pure Dart only.
///   - All fields are immutable getters; implementations may store
///     them however they like (mutable Drift data classes, freezed,
///     plain Dart classes).
///   - `id` is always a String (UUID v4). Integer PKs are migrated
///     to text UUIDs during the v9 → v10 schema migration.
///   - `serverVersion` is monotonic per-row: 0 = never pushed,
///     increments on every successful push. Used for conflict
///     detection (last-write-wins by version + updatedAt).
library;

/// Abstract contract for entities that participate in cloud sync.
///
/// Implementations:
///   - `UserProfile` (Drift data class, via `lib/data/database.dart`)
///   - `Goal`, `Deposit`, `DepositAllocation`, etc.
///   - Any future entity that should sync.
///
/// The Drift layer provides a concrete mixin (`SyncableEntityMixin`)
/// in `lib/data/syncable_entity_mixin.dart` that reads the four sync
/// columns from any table row. Domain code depends only on this
/// abstract interface.
abstract class SyncableEntity {
  /// UUID v4 primary key. Never changes after creation.
  String get id;

  /// When the row was first created (local or remote).
  /// Set once at insert time; never updated.
  DateTime get createdAt;

  /// When the row was last modified locally.
  /// Bumped on every write — used by the sync engine to detect
  /// "dirty" rows that need to be pushed.
  DateTime get updatedAt;

  /// `true` if the row has been pushed to the server AND the server
  /// has acknowledged it (i.e., `serverVersion` is up-to-date).
  ///
  /// The sync engine sets this to `true` after a successful push and
  /// to `false` whenever a local write occurs.
  bool get isSynced;

  /// Monotonic version assigned by the server. Starts at 0 (never
  /// pushed). Increments by 1 on each accepted push.
  ///
  /// Conflict resolution: if two clients push to the same row, the
  /// one with the higher `serverVersion` wins. Ties are broken by
  /// `updatedAt` (last-write-wins).
  int get serverVersion;
}

/// Type-safe alias for the sync status of a row. Useful for the sync
/// engine's queue / dedup logic.
enum SyncStatus {
  /// Row exists locally, has never been pushed.
  pending,

  /// Row was pushed but the server hasn't acknowledged yet (optimistic).
  inFlight,

  /// Row matches the server's version. No action needed.
  synced,

  /// Row was modified locally after being synced. Needs re-push.
  dirty,
}

/// Helper extension to derive a [SyncStatus] from any [SyncableEntity].
extension SyncableEntityX on SyncableEntity {
  /// Compute the current sync status from `isSynced` + `serverVersion`.
  ///
  /// Note: [SyncStatus.inFlight] is not derivable from the entity
  /// alone — the sync engine tracks it in memory while a push is
  /// outstanding. This helper returns [SyncStatus.pending] for any
  /// row with `serverVersion == 0` regardless of `isSynced`.
  SyncStatus get syncStatus {
    if (!isSynced) {
      return serverVersion == 0
          ? SyncStatus.pending
          : SyncStatus.dirty;
    }
    return SyncStatus.synced;
  }
}
