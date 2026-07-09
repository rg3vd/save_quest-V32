/// Phase 4 — Conflict Resolution.
///
/// Pure functions that decide what to do when local and remote versions
/// of the same entity differ. No I/O, no side effects — trivially
/// testable.
///
/// Strategy: Last-Write-Wins (LWW) by `serverVersion`, then by
/// `updatedAt` as a tiebreaker. Soft-deletes always win over updates
/// (a delete is a "write" too).
library;

import '../domain/syncable_entity.dart';
import 'sync_adapter.dart';

/// Outcome of comparing a local entity to a remote document.
enum ConflictResolution {
  /// Local is newer or has higher serverVersion — push local.
  pushLocal,

  /// Remote is newer or has higher serverVersion — pull remote.
  pullRemote,

  /// Both sides agree — no action needed.
  noAction,

  /// Remote is soft-deleted — apply the delete locally.
  applyRemoteDelete,
}

/// Result of [resolveConflict].
class ConflictDecision {
  final ConflictResolution action;
  final String? reason;

  const ConflictDecision(this.action, {this.reason});

  @override
  String toString() =>
      'ConflictDecision($action${reason != null ? ': $reason' : ''})';
}

/// Compare a local entity to a remote document and decide what to do.
///
/// Rules (in order of precedence):
///
/// 1. **Soft-delete precedence**: if remote `deletedAt != null` AND
///    local `isSynced == false`, the remote delete wins (someone else
///    deleted it after we last synced). Apply the delete locally.
///    Exception: if local `serverVersion > remote.serverVersion`, the
///    local update is newer — push it (the remote delete is stale).
///
/// 2. **Local dirty, remote unchanged**: if local `isSynced == false`
///    AND `local.serverVersion == remote.serverVersion`, push local
///    (it's a new edit since last sync).
///
/// 3. **Server version differs**: higher version wins.
///    - `local.sv > remote.sv` → push local
///    - `remote.sv > local.sv` → pull remote
///
/// 4. **Same version, same content (timestamps equal)**: noAction.
///
/// 5. **Same version, different timestamps (rare — clock skew or
///    concurrent writes)**: LWW by `updatedAt`. Higher wins.
///
/// Note: This function does NOT inspect the entity payload. Two
/// entities with the same `serverVersion` and `updatedAt` are
/// considered equal even if their payloads differ — that should not
/// happen in a correctly-implemented backend (the server assigns
/// `serverVersion` and `updatedAt` atomically on each write).
ConflictDecision resolveConflict({
  required SyncableEntity local,
  required SyncDocument remote,
}) {
  // Rule 1: Remote soft-delete.
  if (remote.isDeleted) {
    if (local.serverVersion > remote.serverVersion) {
      return const ConflictDecision(ConflictResolution.pushLocal,
          reason: 'local sv > remote sv; remote delete is stale');
    }
    return const ConflictDecision(ConflictResolution.applyRemoteDelete,
        reason: 'remote is soft-deleted');
  }

  // Rule 2: Local dirty, remote unchanged.
  if (!local.isSynced && local.serverVersion == remote.serverVersion) {
    return const ConflictDecision(ConflictResolution.pushLocal,
        reason: 'local has unsynced changes at same sv');
  }

  // Rule 3: Server version differs.
  if (local.serverVersion > remote.serverVersion) {
    return const ConflictDecision(ConflictResolution.pushLocal,
        reason: 'local sv > remote sv');
  }
  if (remote.serverVersion > local.serverVersion) {
    return const ConflictDecision(ConflictResolution.pullRemote,
        reason: 'remote sv > local sv');
  }

  // Rule 4 & 5: Same version — compare timestamps.
  if (local.updatedAt == remote.updatedAt) {
    return const ConflictDecision(ConflictResolution.noAction,
        reason: 'same sv and updatedAt');
  }
  if (local.updatedAt.isAfter(remote.updatedAt)) {
    return const ConflictDecision(ConflictResolution.pushLocal,
        reason: 'LWW: local updatedAt is newer');
  }
  return const ConflictDecision(ConflictResolution.pullRemote,
      reason: 'LWW: remote updatedAt is newer');
}

/// Decide what to do when the local entity does not exist remotely
/// (e.g. created locally but never pushed, or remote was deleted and
/// we don't have it locally).
ConflictDecision resolveLocalOnly({
  required SyncableEntity local,
}) {
  if (local.isSynced) {
    // Local claims to be synced but remote doesn't have it — someone
    // else deleted it remotely. Treat as noAction (the local copy
    // will be cleaned up by a separate GC pass, or the user can
    // explicitly re-push).
    return const ConflictDecision(ConflictResolution.noAction,
        reason: 'local synced but remote missing (stale or GC candidate)');
  }
  return const ConflictDecision(ConflictResolution.pushLocal,
      reason: 'local-only dirty entity');
}

/// Decide what to do when the remote document has no local counterpart
/// (e.g. created on another device).
ConflictDecision resolveRemoteOnly({
  required SyncDocument remote,
}) {
  if (remote.isDeleted) {
    // Remote was created and then deleted before we ever saw it —
    // skip. No need to materialize a local row just to soft-delete it.
    return const ConflictDecision(ConflictResolution.noAction,
        reason: 'remote-only deleted (skip)');
  }
  return const ConflictDecision(ConflictResolution.pullRemote,
      reason: 'remote-only new entity');
}
