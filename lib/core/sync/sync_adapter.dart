/// Phase 4 — Cloud Sync Engine.
///
/// Abstract backend contract for cloud sync storage. The [SyncQueueService]
/// depends only on this interface, so it can be tested with the in-memory
/// fake ([InMemorySyncAdapter]) and deployed with [FirestoreSyncAdapter]
/// (or any future backend: Supabase, custom REST, etc.).
///
/// The contract is intentionally minimal:
///   - [fetchRemoteVersions] — pull-only metadata (cheap)
///   - [fetchRemoteBatch] — pull full documents for ids that need update
///   - [pushBatch] — atomic upsert of local dirty rows
///
/// Conflict resolution (LWW) lives entirely in [SyncQueueService] — the
/// adapter is "dumb storage" that reports what it has and accepts what
/// it's given.
library;

/// Serialized form of a syncable entity for transport to/from the backend.
/// The adapter is responsible for any encryption / encoding.
class SyncDocument {
  /// Entity UUID — matches the local Drift PK.
  final String id;

  /// Table/collection name (e.g. 'goals', 'deposits').
  final String collection;

  /// Server-assigned monotonic version. 0 means "not yet pushed".
  final int serverVersion;

  /// Last-modified timestamp on the server side (UTC).
  final DateTime updatedAt;

  /// Soft-delete timestamp. Non-null means the entity was deleted
  /// remotely and should be locally soft-deleted on pull.
  final DateTime? deletedAt;

  /// Opaque payload — the adapter does NOT inspect this. The
  /// [SyncQueueService] serializes the Drift row to JSON and stores
  /// it here; the adapter stores it verbatim (possibly encrypted).
  final Map<String, dynamic> data;

  const SyncDocument({
    required this.id,
    required this.collection,
    required this.serverVersion,
    required this.updatedAt,
    required this.deletedAt,
    required this.data,
  });

  /// Whether this document represents a remotely-deleted entity.
  bool get isDeleted => deletedAt != null;

  @override
  String toString() =>
      'SyncDocument(id: $id, collection: $collection, sv: $serverVersion, '
      'updatedAt: $updatedAt, deleted: $isDeleted)';
}

/// Lightweight metadata returned by [ISyncAdapter.fetchRemoteVersions].
/// Pulling only {id, serverVersion, updatedAt, deletedAt} is much
/// cheaper than pulling full documents; the service requests full docs
/// only for ids where the version differs.
class SyncVersionInfo {
  final String id;
  final String collection;
  final int serverVersion;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  const SyncVersionInfo({
    required this.id,
    required this.collection,
    required this.serverVersion,
    required this.updatedAt,
    required this.deletedAt,
  });

  bool get isDeleted => deletedAt != null;
}

/// Result of a [ISyncAdapter.pushBatch] call.
class PushBatchResult {
  /// Ids successfully pushed. The caller should bump their
  /// `server_version` and set `is_synced = true`.
  final List<String> pushedIds;

  /// Ids that failed (network, permission, validation). The caller
  /// keeps them `is_synced = false` for retry.
  final List<String> failedIds;

  /// New server versions assigned to each pushed id. Keyed by id.
  /// Always present for ids in [pushedIds]; absent for [failedIds].
  final Map<String, int> newServerVersions;

  /// Human-readable error message if the entire batch failed.
  /// Per-row errors are not surfaced — the caller treats any id not
  /// in [pushedIds] as failed.
  final String? batchError;

  const PushBatchResult({
    required this.pushedIds,
    required this.failedIds,
    required this.newServerVersions,
    this.batchError,
  });

  bool get succeeded => batchError == null;
}

/// Abstract backend contract.
///
/// Implementations:
///   - [InMemorySyncAdapter] — test fake, no I/O
///   - [FirestoreSyncAdapter] — production, uses cloud_firestore
///   - (future) SupabaseSyncAdapter, RestSyncAdapter, etc.
abstract class ISyncAdapter {
  /// Authentication state. The service will not push/pull while this
  /// is `false`. Implementations should update this from the auth
  /// provider (Firebase Auth, custom JWT, etc.).
  Future<bool> get isAuthenticated;

  /// Currently authenticated user id. Used to namespace documents
  /// (e.g. Firestore path: `users/{uid}/goals/{id}`). Returns `null`
  /// when not authenticated.
  Future<String?> get currentUserId;

  /// Fetch lightweight version metadata for all documents in [collections]
  /// belonging to the current user.
  ///
  /// Used by [SyncQueueService.pull] to detect which remote documents
  /// are newer than local without transferring full payloads.
  ///
  /// Throws if not authenticated.
  Future<List<SyncVersionInfo>> fetchRemoteVersions(
      Set<String> collections);

  /// Fetch full documents for the given (collection, id) pairs.
  ///
  /// Called by [SyncQueueService.pull] only for ids where
  /// `remote.serverVersion != local.serverVersion`.
  ///
  /// Throws if not authenticated.
  Future<List<SyncDocument>> fetchRemoteBatch(
      List<({String collection, String id})> ids);

  /// Atomically upsert a batch of documents.
  ///
  /// The implementation MUST either commit all [documents] or none.
  /// Firestore's `WriteBatch.commit()` provides this guarantee; other
  /// backends must use a transaction.
  ///
  /// Returns the new server versions assigned to each successfully
  /// pushed document. Failed ids remain at their previous version.
  ///
  /// Throws if not authenticated.
  Future<PushBatchResult> pushBatch(List<SyncDocument> documents);

  /// Stream of connection state changes. Emits `false` when offline,
  /// `true` when online. Used by [SyncQueueService] to retry pending
  /// pushes when connectivity is restored.
  Stream<bool> get connectionState;
}

/// Exception thrown by [ISyncAdapter] methods when authentication
/// is required but not available.
class NotAuthenticatedException implements Exception {
  const NotAuthenticatedException();
  @override
  String toString() =>
      'NotAuthenticatedException: sync requires an authenticated user';
}

/// Exception thrown when a push fails due to a network error.
/// The caller should retry with exponential backoff.
class SyncNetworkException implements Exception {
  final String message;
  final int? statusCode;
  const SyncNetworkException(this.message, {this.statusCode});
  @override
  String toString() =>
      'SyncNetworkException: $message${statusCode != null ? ' (HTTP $statusCode)' : ''}';
}

/// Exception thrown when conflict resolution cannot determine a winner
/// (should not happen with LWW, but reserved for future strategies).
class UnresolvableConflictException implements Exception {
  final String id;
  final String collection;
  final int localVersion;
  final int remoteVersion;
  const UnresolvableConflictException({
    required this.id,
    required this.collection,
    required this.localVersion,
    required this.remoteVersion,
  });
  @override
  String toString() =>
      'UnresolvableConflictException: $collection/$id local=$localVersion '
      'remote=$remoteVersion';
}
