/// Phase 4 — Sync Queue Service.
///
/// Orchestrates push and pull between the local Drift database and a
/// remote backend via [ISyncAdapter]. Conflict resolution uses
/// Last-Write-Wins (LWW) by `serverVersion`, then by `updatedAt`.
///
/// Offline-first: all local writes go to Drift first with
/// `is_synced = false`. The sync engine picks them up on the next
/// [push] cycle (manual trigger, periodic WorkManager, or
/// connectivity-restored event).
///
/// Atomicity: [push] uses [ISyncAdapter.pushBatch] which is expected
/// to be atomic (Firestore WriteBatch.commit() provides this). On
/// failure, all rows remain `is_synced = false` for retry.
library;

import 'dart:async';
import 'dart:math' as math;
import 'package:drift/drift.dart' show Value, InsertMode;
import '../../data/database.dart';
import '../domain/syncable_entity.dart';
import 'conflict_resolver.dart';
import 'entity_serializer.dart';
import 'sync_adapter.dart';

/// Outcome of a single sync cycle ([push] + [pull]).
class SyncCycleResult {
  final int pushedCount;
  final int pulledCount;
  final int conflictsResolved;
  final int deletedCount;
  final List<String> errors;

  const SyncCycleResult({
    required this.pushedCount,
    required this.pulledCount,
    required this.conflictsResolved,
    required this.deletedCount,
    required this.errors,
  });

  bool get succeeded => errors.isEmpty;

  @override
  String toString() =>
      'SyncCycleResult(pushed: $pushedCount, pulled: $pulledCount, '
      'conflicts: $conflictsResolved, deleted: $deletedCount, '
      'errors: ${errors.length})';
}

/// Thrown when a sync cycle cannot start because the user is not
/// authenticated.
class SyncNotAuthenticatedException implements Exception {
  const SyncNotAuthenticatedException();
  @override
  String toString() =>
      'SyncNotAuthenticatedException: cannot sync without auth';
}

class SyncQueueService {
  final AppDatabase _db;
  final ISyncAdapter _adapter;
  final SerializerRegistry _serializers;

  /// Maximum push batch size. Firestore's WriteBatch supports 500 ops;
  /// we use 450 to leave headroom for metadata writes.
  static const int _maxBatchSize = 450;

  /// Maximum retry attempts for a single push cycle on network error.
  static const int _maxRetries = 3;

  SyncQueueService({
    required AppDatabase db,
    required ISyncAdapter adapter,
    SerializerRegistry? serializers,
  })  : _db = db,
        _adapter = adapter,
        _serializers = serializers ?? SerializerRegistry();

  /// Run a full sync cycle: push dirty rows, then pull remote updates.
  ///
  /// Returns aggregated counts. Throws [SyncNotAuthenticatedException]
  /// if the user is not authenticated.
  Future<SyncCycleResult> runCycle() async {
    final errors = <String>[];
    final authed = await _adapter.isAuthenticated;
    if (!authed) throw const SyncNotAuthenticatedException();

    int pushed = 0;
    int pulled = 0;
    int conflicts = 0;
    int deleted = 0;

    // Phase 1: Push.
    try {
      final pushResult = await _pushWithRetry();
      pushed = pushResult.pushedCount;
      deleted = pushResult.deletedCount;
      if (pushResult.error != null) {
        errors.add(pushResult.error!);
      }
    } catch (e) {
      errors.add('Push failed: $e');
    }

    // Phase 2: Pull (only if push didn't catastrophically fail).
    try {
      final pullResult = await _pull();
      pulled = pullResult.pulledCount;
      conflicts = pullResult.conflictsResolved;
      deleted += pullResult.deletedCount;
      if (pullResult.error != null) {
        errors.add(pullResult.error!);
      }
    } catch (e) {
      errors.add('Pull failed: $e');
    }

    return SyncCycleResult(
      pushedCount: pushed,
      pulledCount: pulled,
      conflictsResolved: conflicts,
      deletedCount: deleted,
      errors: errors,
    );
  }

  /// Push-only cycle. Useful for testing and for "force push" buttons.
  Future<({int pushedCount, int deletedCount, String? error})> push() async {
    final authed = await _adapter.isAuthenticated;
    if (!authed) throw const SyncNotAuthenticatedException();
    return _pushWithRetry();
  }

  /// Pull-only cycle. Useful for "refresh" actions.
  Future<({int pulledCount, int conflictsResolved, int deletedCount, String? error})>
      pull() async {
    final authed = await _adapter.isAuthenticated;
    if (!authed) throw const SyncNotAuthenticatedException();
    return _pull();
  }

  // ----- Push implementation -----

  Future<({int pushedCount, int deletedCount, String? error})>
      _pushWithRetry() async {
    int attempt = 0;
    while (true) {
      try {
        return await _pushOnce();
      } on SyncNetworkException catch (e) {
        attempt++;
        if (attempt >= _maxRetries) {
          return (pushedCount: 0, deletedCount: 0, error: e.toString());
        }
        // Exponential backoff: 1s, 2s, 4s, ...
        final delay = Duration(seconds: math.pow(2, attempt - 1).toInt());
        await Future.delayed(delay);
      }
    }
  }

  Future<({int pushedCount, int deletedCount, String? error})> _pushOnce() async {
    // 1. Collect all dirty rows (is_synced = false) across all syncable
    //    tables. We read each table separately because Drift doesn't
    //    expose a generic "select where is_synced = false".
    final dirtyDocs = <SyncDocument>[];
    int deletedCount = 0;

    // Goals
    final goals = await (_db.select(_db.goals)
          ..where((t) => t.isSynced.equals(false)))
        .get();
    for (final g in goals) {
      final serializer = _serializers.forCollection('goals')!;
      // Soft-delete: Goals table has no is_deleted column, so we
      // don't push deletes for it. (Goals are hard-deleted locally.)
      dirtyDocs.add(serializer.toDocument(g));
    }

    // Deposits (support soft-delete via is_deleted column)
    final deposits = await (_db.select(_db.deposits)
          ..where((t) => t.isSynced.equals(false)))
        .get();
    for (final d in deposits) {
      final serializer = _serializers.forCollection('deposits')!;
      if (d.isDeleted) {
        dirtyDocs.add(serializer.toDocument(d, deletedAt: d.updatedAt));
        deletedCount++;
      } else {
        dirtyDocs.add(serializer.toDocument(d));
      }
    }

    // DepositAllocations
    final allocations = await (_db.select(_db.depositAllocations)
          ..where((t) => t.isSynced.equals(false)))
        .get();
    for (final a in allocations) {
      final serializer = _serializers.forCollection('deposit_allocations')!;
      dirtyDocs.add(serializer.toDocument(a));
    }

    // UserProfiles
    final profiles = await (_db.select(_db.userProfiles)
          ..where((t) => t.isSynced.equals(false)))
        .get();
    for (final p in profiles) {
      final serializer = _serializers.forCollection('user_profiles')!;
      dirtyDocs.add(serializer.toDocument(p));
    }

    if (dirtyDocs.isEmpty) {
      return (pushedCount: 0, deletedCount: 0, error: null);
    }

    // 2. Push in batches of _maxBatchSize.
    int totalPushed = 0;
    for (var i = 0; i < dirtyDocs.length; i += _maxBatchSize) {
      final batch = dirtyDocs.sublist(
          i, math.min(i + _maxBatchSize, dirtyDocs.length));
      final result = await _adapter.pushBatch(batch);
      totalPushed += result.pushedIds.length;

      // 3. Update local rows: is_synced = true, server_version = newVersion.
      await _markSynced(result, batch);
    }

    return (pushedCount: totalPushed, deletedCount: deletedCount, error: null);
  }

  /// Mark pushed rows as synced and bump their server_version.
  Future<void> _markSynced(
      PushBatchResult result, List<SyncDocument> batch) async {
    final byCollection = <String, List<SyncDocument>>{};
    for (final doc in batch) {
      byCollection.putIfAbsent(doc.collection, () => []).add(doc);
    }

    for (final entry in byCollection.entries) {
      final collection = entry.key;
      final docs = entry.value;
      final pushedIds = docs
          .where((d) => result.pushedIds.contains(d.id))
          .map((d) => (d.id, result.newServerVersions[d.id]!))
          .toList();

      if (pushedIds.isEmpty) continue;

      await _db.transaction(() async {
        for (final (id, newVersion) in pushedIds) {
          await _updateSyncFields(collection, id, newVersion);
        }
      });
    }
  }

  /// Update `is_synced = true` and `server_version = ?` for a single row.
  Future<void> _updateSyncFields(
      String collection, String id, int newVersion) async {
    switch (collection) {
      case 'goals':
        await (_db.update(_db.goals)..where((t) => t.id.equals(id))).write(
          GoalsCompanion(
            isSynced: const Value(true),
            serverVersion: Value(newVersion),
            updatedAt: Value(DateTime.now()),
          ),
        );
        break;
      case 'deposits':
        await (_db.update(_db.deposits)..where((t) => t.id.equals(id)))
            .write(
          DepositsCompanion(
            isSynced: const Value(true),
            serverVersion: Value(newVersion),
            updatedAt: Value(DateTime.now()),
          ),
        );
        break;
      case 'deposit_allocations':
        await (_db.update(_db.depositAllocations)
              ..where((t) => t.id.equals(id)))
            .write(
          DepositAllocationsCompanion(
            isSynced: const Value(true),
            serverVersion: Value(newVersion),
            updatedAt: Value(DateTime.now()),
          ),
        );
        break;
      case 'user_profiles':
        await (_db.update(_db.userProfiles)..where((t) => t.id.equals(id)))
            .write(
          UserProfilesCompanion(
            isSynced: const Value(true),
            serverVersion: Value(newVersion),
            updatedAt: Value(DateTime.now()),
          ),
        );
        break;
    }
  }

  // ----- Pull implementation -----

  Future<({int pulledCount, int conflictsResolved, int deletedCount, String? error})>
      _pull() async {
    final collections = _serializers.collections;
    final remoteVersions = await _adapter.fetchRemoteVersions(collections);

    // Build a map of (collection, id) → SyncVersionInfo for quick lookup.
    final remoteIndex = <String, SyncVersionInfo>{};
    for (final v in remoteVersions) {
      remoteIndex['${v.collection}/${v.id}'] = v;
    }

    // Collect local versions for comparison. We wrap each row in a
    // lightweight [_LocalEntityView] that adapts the Drift data class
    // to the [SyncableEntity] contract without requiring the data class
    // to implement it (Phase 3.5 will add `implements SyncableEntity`).
    final localIndex = <String, _LocalEntityView>{};
    final localGoals = await _db.select(_db.goals).get();
    for (final g in localGoals) {
      localIndex['goals/${g.id}'] = _LocalEntityView(
        id: g.id,
        createdAt: g.createdAt,
        updatedAt: g.updatedAt ?? g.createdAt,
        isSynced: g.isSynced,
        serverVersion: g.serverVersion,
      );
    }
    final localDeposits = await _db.select(_db.deposits).get();
    for (final d in localDeposits) {
      localIndex['deposits/${d.id}'] = _LocalEntityView(
        id: d.id,
        createdAt: d.createdAt,
        updatedAt: d.updatedAt ?? d.createdAt,
        isSynced: d.isSynced,
        serverVersion: d.serverVersion,
        isDeleted: d.isDeleted,
      );
    }
    final localAllocations = await _db.select(_db.depositAllocations).get();
    for (final a in localAllocations) {
      localIndex['deposit_allocations/${a.id}'] = _LocalEntityView(
        id: a.id,
        createdAt: a.createdAt,
        updatedAt: a.updatedAt ?? a.createdAt,
        isSynced: a.isSynced,
        serverVersion: a.serverVersion,
      );
    }
    final localProfiles = await _db.select(_db.userProfiles).get();
    for (final p in localProfiles) {
      localIndex['user_profiles/${p.id}'] = _LocalEntityView(
        id: p.id,
        createdAt: p.createdAt ?? DateTime.now(),
        updatedAt: p.updatedAt ?? p.createdAt ?? DateTime.now(),
        isSynced: p.isSynced,
        serverVersion: p.serverVersion,
      );
    }

    // Decide which (collection, id) pairs need a full-document fetch.
    final toFetch = <({String collection, String id})>[];
    int conflictsResolved = 0;
    int deletedCount = 0;

    for (final remoteKey in remoteIndex.keys) {
      final remote = remoteIndex[remoteKey]!;
      final local = localIndex[remoteKey];

      if (local == null) {
        // Remote-only.
        final decision = resolveRemoteOnly(remote: _versionInfoToDoc(remote));
        if (decision.action == ConflictResolution.pullRemote) {
          toFetch.add((collection: remote.collection, id: remote.id));
        }
        continue;
      }

      // Both exist — compare. We construct a SyncDocument envelope for
      // the remote version info (no payload needed for conflict
      // resolution).
      final remoteDoc = SyncDocument(
        id: remote.id,
        collection: remote.collection,
        serverVersion: remote.serverVersion,
        updatedAt: remote.updatedAt,
        deletedAt: remote.deletedAt,
        data: const {},
      );
      final decision = resolveConflict(local: local, remote: remoteDoc);
      conflictsResolved++;
      switch (decision.action) {
        case ConflictResolution.pushLocal:
          // Will be picked up by next push cycle — no fetch needed.
          break;
        case ConflictResolution.pullRemote:
          toFetch.add((collection: remote.collection, id: remote.id));
          break;
        case ConflictResolution.applyRemoteDelete:
          // Soft-delete locally.
          await _applyLocalSoftDelete(remote.collection, remote.id);
          deletedCount++;
          break;
        case ConflictResolution.noAction:
          break;
      }
    }

    if (toFetch.isEmpty) {
      return (
        pulledCount: 0,
        conflictsResolved: conflictsResolved,
        deletedCount: deletedCount,
        error: null,
      );
    }

    // Fetch full documents for the pairs that need updating.
    final remoteDocs = await _adapter.fetchRemoteBatch(toFetch);
    int pulledCount = 0;
    for (final doc in remoteDocs) {
      await _upsertLocal(doc);
      pulledCount++;
    }

    return (
      pulledCount: pulledCount,
      conflictsResolved: conflictsResolved,
      deletedCount: deletedCount,
      error: null,
    );
  }

  /// Convert a [SyncVersionInfo] to a [SyncDocument] envelope for
  /// conflict resolution. Payload is empty — only envelope fields
  /// are used by [resolveConflict].
  SyncDocument _versionInfoToDoc(SyncVersionInfo v) {
    return SyncDocument(
      id: v.id,
      collection: v.collection,
      serverVersion: v.serverVersion,
      updatedAt: v.updatedAt,
      deletedAt: v.deletedAt,
      data: const {},
    );
  }

  /// Upsert a remote document into the local Drift database.
  /// Marks the row as synced (is_synced = true).
  Future<void> _upsertLocal(SyncDocument doc) async {
    final serializer = _serializers.forCollection(doc.collection);
    if (serializer == null) return;

    switch (doc.collection) {
      case 'goals':
        final row = serializer.fromDocument(doc) as Goal;
        await _db.into(_db.goals).insert(
              row.copyWith(
                isSynced: true,
                serverVersion: doc.serverVersion,
              ),
              mode: InsertMode.insertOrReplace,
            );
        break;
      case 'deposits':
        final row = serializer.fromDocument(doc) as Deposit;
        await _db.into(_db.deposits).insert(
              row.copyWith(
                isSynced: true,
                serverVersion: doc.serverVersion,
              ),
              mode: InsertMode.insertOrReplace,
            );
        break;
      case 'deposit_allocations':
        final row = serializer.fromDocument(doc) as DepositAllocation;
        await _db.into(_db.depositAllocations).insert(
              row.copyWith(
                isSynced: true,
                serverVersion: doc.serverVersion,
              ),
              mode: InsertMode.insertOrReplace,
            );
        break;
      case 'user_profiles':
        final row = serializer.fromDocument(doc) as UserProfile;
        await _db.into(_db.userProfiles).insert(
              row.copyWith(
                isSynced: true,
                serverVersion: doc.serverVersion,
              ),
              mode: InsertMode.insertOrReplace,
            );
        break;
    }
  }

  /// Apply a remote soft-delete locally.
  ///
  /// For tables that have an `is_deleted` column (Deposits), we set
  /// it to true. For tables without one (Goals, DepositAllocations,
  /// UserProfiles), we hard-delete the row — there's no "undo" for
  /// these entities, and the remote delete is authoritative.
  Future<void> _applyLocalSoftDelete(
      String collection, String id) async {
    switch (collection) {
      case 'goals':
        await (_db.delete(_db.goals)..where((t) => t.id.equals(id))).go();
        break;
      case 'deposits':
        await (_db.update(_db.deposits)..where((t) => t.id.equals(id)))
            .write(const DepositsCompanion(isDeleted: Value(true)));
        break;
      case 'deposit_allocations':
        await (_db.delete(_db.depositAllocations)
              ..where((t) => t.id.equals(id)))
            .go();
        break;
      case 'user_profiles':
        // Don't hard-delete user profile — that would orphan the user.
        // Instead, mark as synced and leave the row intact.
        await (_db.update(_db.userProfiles)..where((t) => t.id.equals(id)))
            .write(const UserProfilesCompanion(isSynced: Value(true)));
        break;
    }
  }
}

/// Lightweight adapter that wraps a Drift row's sync fields so they
/// can be compared via [resolveConflict] without requiring the Drift
/// data class to implement [SyncableEntity].
///
/// Phase 3.5 will make Drift data classes implement [SyncableEntity]
/// directly; this adapter will then be unnecessary.
class _LocalEntityView implements SyncableEntity {
  @override
  final String id;
  @override
  final DateTime createdAt;
  @override
  final DateTime updatedAt;
  @override
  final bool isSynced;
  @override
  final int serverVersion;

  /// True for Deposits that have `is_deleted = true`. Used by
  /// conflict resolution to decide whether to push a delete.
  final bool isDeleted;

  _LocalEntityView({
    required this.id,
    required this.createdAt,
    required this.updatedAt,
    required this.isSynced,
    required this.serverVersion,
    this.isDeleted = false,
  });
}
