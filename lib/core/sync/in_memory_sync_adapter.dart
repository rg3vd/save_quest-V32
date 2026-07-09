/// Phase 4 — In-memory sync adapter for tests.
///
/// Drop-in fake for [ISyncAdapter] that stores documents in a plain
/// Dart `Map`. No I/O, no async delays (by default), no auth — perfect
/// for unit-testing [SyncQueueService] without a Firebase emulator.
///
/// Simulated behaviors:
///   - [isAuthenticated] defaults to `true`; set `authed = false` to
///     simulate logged-out state.
///   - [connectionState] defaults to a stream that emits `true`;
///     call [setOnline] to flip it.
///   - [pushBatch] is atomic: if [failNextPush] is `true`, the entire
///     batch fails with a [SyncNetworkException].
///   - Server version assignment: monotonically incrementing per
///     document, starting at 1.
library;

import 'dart:async';
import 'sync_adapter.dart';

class InMemorySyncAdapter implements ISyncAdapter {
  /// (collection, id) → SyncDocument. The "remote database".
  final Map<String, SyncDocument> _docs = {};

  /// Per-document server version counter. Bumped on every push.
  final Map<String, int> _versions = {};

  /// Authentication flag. Tests can flip this to simulate logout.
  bool authed = true;

  /// Simulated user id. Defaults to 'test-user'.
  final String _userId = 'test-user';

  /// If `true`, the next [pushBatch] call throws [SyncNetworkException].
  /// Auto-resets to `false` after the throw.
  bool failNextPush = false;

  /// If `true`, the next [fetchRemoteVersions] / [fetchRemoteBatch]
  /// call throws [SyncNetworkException].
  bool failNextFetch = false;

  /// Stream controller for connection state.
  final StreamController<bool> _connectionController =
      StreamController<bool>.broadcast();

  InMemorySyncAdapter() {
    _connectionController.add(true); // start online
  }

  // ----- Test helpers -----

  /// Directly insert a document into the "remote" store, bypassing
  /// [pushBatch]. Useful for seeding test fixtures.
  void seedDocument(SyncDocument doc) {
    _docs['${doc.collection}/${doc.id}'] = doc;
    _versions['${doc.collection}/${doc.id}'] = doc.serverVersion;
  }

  /// Flip the simulated connection state.
  void setOnline(bool online) {
    _connectionController.add(online);
  }

  /// Total number of documents in the remote store (excluding
  /// soft-deleted ones).
  int get activeCount =>
      _docs.values.where((d) => !d.isDeleted).length;

  /// All documents (including soft-deleted) for inspection.
  List<SyncDocument> get allDocuments => _docs.values.toList();

  // ----- ISyncAdapter -----

  @override
  Future<bool> get isAuthenticated async => authed;

  @override
  Future<String?> get currentUserId async => authed ? _userId : null;

  @override
  Future<List<SyncVersionInfo>> fetchRemoteVersions(
      Set<String> collections) async {
    if (!authed) throw const NotAuthenticatedException();
    if (failNextFetch) {
      failNextFetch = false;
      throw const SyncNetworkException('simulated fetch failure');
    }
    return _docs.values
        .where((d) => collections.contains(d.collection))
        .map((d) => SyncVersionInfo(
              id: d.id,
              collection: d.collection,
              serverVersion: d.serverVersion,
              updatedAt: d.updatedAt,
              deletedAt: d.deletedAt,
            ))
        .toList();
  }

  @override
  Future<List<SyncDocument>> fetchRemoteBatch(
      List<({String collection, String id})> ids) async {
    if (!authed) throw const NotAuthenticatedException();
    if (failNextFetch) {
      failNextFetch = false;
      throw const SyncNetworkException('simulated fetch failure');
    }
    return ids
        .map((key) => _docs['${key.collection}/${key.id}'])
        .whereType<SyncDocument>()
        .toList();
  }

  @override
  Future<PushBatchResult> pushBatch(List<SyncDocument> documents) async {
    if (!authed) throw const NotAuthenticatedException();
    if (failNextPush) {
      failNextPush = false;
      throw const SyncNetworkException('simulated push failure');
    }

    final pushedIds = <String>[];
    final newVersions = <String, int>{};

    for (final doc in documents) {
      final key = '${doc.collection}/${doc.id}';
      final newVersion = (_versions[key] ?? 0) + 1;
      final stored = SyncDocument(
        id: doc.id,
        collection: doc.collection,
        serverVersion: newVersion,
        updatedAt: DateTime.now().toUtc(),
        deletedAt: doc.deletedAt,
        data: Map<String, dynamic>.from(doc.data),
      );
      _docs[key] = stored;
      _versions[key] = newVersion;
      pushedIds.add(doc.id);
      newVersions[doc.id] = newVersion;
    }

    return PushBatchResult(
      pushedIds: pushedIds,
      failedIds: const [],
      newServerVersions: newVersions,
    );
  }

  @override
  Stream<bool> get connectionState => _connectionController.stream;

  /// Cleanup — close the stream controller.
  void dispose() {
    _connectionController.close();
  }
}
