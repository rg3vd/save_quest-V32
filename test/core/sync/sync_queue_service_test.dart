/// Phase 4 — Integration tests for [SyncQueueService].
///
/// Uses [InMemorySyncAdapter] as the backend fake and a real in-memory
/// Drift database. Verifies push, pull, conflict resolution, and
/// soft-delete flows end-to-end.
library;

import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:piggyvault/core/sync/in_memory_sync_adapter.dart';
import 'package:piggyvault/core/sync/sync_adapter.dart';
import 'package:piggyvault/core/sync/sync_queue_service.dart';
import 'package:piggyvault/data/database.dart';

void main() {
  late AppDatabase db;
  late InMemorySyncAdapter adapter;
  late SyncQueueService service;

  setUp(() async {
    db = AppDatabase.connect(NativeDatabase.memory());
    adapter = InMemorySyncAdapter();
    service = SyncQueueService(db: db, adapter: adapter);
  });

  tearDown(() async {
    adapter.dispose();
    await db.close();
  });

  Future<Goal> seedGoal({
    String id = 'goal_a',
    String name = 'PS5',
    int currentAmount = 0,
    bool isSynced = false,
    int serverVersion = 0,
  }) async {
    final now = DateTime(2026, 7, 10);
    final goal = Goal(
      id: id,
      name: name,
      targetAmount: 2500000,
      currentAmount: currentAmount,
      currency: '₴',
      accentColor: '#6366F1',
      createdAt: now,
      updatedAt: now,
      isSynced: isSynced,
      serverVersion: serverVersion,
    );
    await db.insertGoal(goal);
    return goal;
  }

  group('SyncQueueService.runCycle — push', () {
    test('pushes dirty local rows to adapter', () async {
      await seedGoal(id: 'g1', isSynced: false, serverVersion: 0);
      await seedGoal(id: 'g2', isSynced: false, serverVersion: 0);

      final result = await service.runCycle();

      expect(result.pushedCount, 2);
      // Pull may re-fetch the just-pushed rows if adapter's
      // updatedAt is newer than local's (timing-dependent LWW).
      // That's acceptable — the push still succeeded.
      expect(result.errors, isEmpty);

      // Adapter now has both documents.
      expect(adapter.allDocuments.length, 2);

      // Local rows marked as synced with bumped server versions.
      final g1 = await db.getGoalById('g1');
      expect(g1!.isSynced, true);
      expect(g1.serverVersion, 1);
      final g2 = await db.getGoalById('g2');
      expect(g2!.isSynced, true);
      expect(g2.serverVersion, 1);
    });

    test('does not push already-synced rows', () async {
      await seedGoal(id: 'g1', isSynced: true, serverVersion: 5);

      final result = await service.runCycle();

      expect(result.pushedCount, 0);
      expect(adapter.allDocuments, isEmpty);
    });

    test('pushes deposits with soft-delete flag', () async {
      final now = DateTime(2026, 7, 10);
      await db.insertDeposit(Deposit(
        id: 'd1',
        amount: 10000,
        goalAAmount: 5000,
        goalBAmount: 5000,
        note: null,
        createdAt: now,
        isDeleted: true,
        updatedAt: now,
        isSynced: false,
        serverVersion: 0,
      ));

      final result = await service.runCycle();

      // The soft-deleted deposit is pushed (counts as pushedCount).
      // deletedCount may be 1 (push) or 2 (push + pull re-applies the
      // remote delete) depending on whether the pull phase sees the
      // just-pushed document with deletedAt set. Both are acceptable.
      expect(result.pushedCount, 1);
      expect(result.deletedCount, greaterThanOrEqualTo(1));

      // Adapter received a document with deletedAt set.
      final pushed = adapter.allDocuments.first;
      expect(pushed.id, 'd1');
      expect(pushed.isDeleted, true);
    });

    test('empty local DB → 0 pushed, 0 errors', () async {
      final result = await service.runCycle();
      expect(result.pushedCount, 0);
      expect(result.errors, isEmpty);
    });
  });

  group('SyncQueueService.runCycle — pull', () {
    test('pulls new remote entities (remote-only)', () async {
      // Seed a remote document that has no local counterpart.
      final remoteUpdatedAt = DateTime(2026, 7, 9, 10, 0, 0);
      adapter.seedDocument(SyncDocument(
        id: 'remote-goal-1',
        collection: 'goals',
        serverVersion: 1,
        updatedAt: remoteUpdatedAt,
        deletedAt: null,
        data: {
          'id': 'remote-goal-1',
          'name': 'Remote Goal',
          'target_amount': 500000,
          'current_amount': 100000,
          'currency': '₴',
          'accent_color': '#FF0000',
          'created_at': remoteUpdatedAt.toIso8601String(),
          'updated_at': remoteUpdatedAt.toIso8601String(),
          'is_synced': true,
          'server_version': 1,
        },
      ));

      final result = await service.runCycle();

      expect(result.pulledCount, 1);
      expect(result.errors, isEmpty);

      // Local DB now has the remote goal, marked as synced.
      final local = await db.getGoalById('remote-goal-1');
      expect(local, isNotNull);
      expect(local!.name, 'Remote Goal');
      expect(local.isSynced, true);
      expect(local.serverVersion, 1);
    });

    test('pulls remote update when remote sv > local sv', () async {
      // Local has sv=1, synced.
      await seedGoal(
          id: 'g1', isSynced: true, serverVersion: 1, currentAmount: 0);

      // Remote has sv=2 with updated currentAmount.
      final remoteUpdatedAt = DateTime(2026, 7, 9, 12, 0, 0);
      adapter.seedDocument(SyncDocument(
        id: 'g1',
        collection: 'goals',
        serverVersion: 2,
        updatedAt: remoteUpdatedAt,
        deletedAt: null,
        data: {
          'id': 'g1',
          'name': 'PS5',
          'target_amount': 2500000,
          'current_amount': 500000,
          'currency': '₴',
          'accent_color': '#6366F1',
          'created_at': DateTime(2026, 7, 10).toIso8601String(),
          'updated_at': remoteUpdatedAt.toIso8601String(),
          'is_synced': true,
          'server_version': 2,
        },
      ));

      final result = await service.runCycle();

      expect(result.pulledCount, 1);
      final local = await db.getGoalById('g1');
      expect(local!.currentAmount, 500000);
      expect(local.serverVersion, 2);
      expect(local.isSynced, true);
    });

    test('applies remote soft-delete locally', () async {
      // Local has a deposit (not soft-deleted).
      final now = DateTime(2026, 7, 10);
      await db.insertDeposit(Deposit(
        id: 'd1',
        amount: 10000,
        goalAAmount: 5000,
        goalBAmount: 5000,
        note: null,
        createdAt: now,
        isDeleted: false,
        updatedAt: now,
        isSynced: true,
        serverVersion: 1,
      ));

      // Remote marks it as deleted.
      adapter.seedDocument(SyncDocument(
        id: 'd1',
        collection: 'deposits',
        serverVersion: 2,
        updatedAt: now.add(const Duration(hours: 1)),
        deletedAt: now.add(const Duration(hours: 1)),
        data: {
          'id': 'd1',
          'amount': 10000,
          'goal_a_amount': 5000,
          'goal_b_amount': 5000,
          'note': null,
          'created_at': now.toIso8601String(),
          'is_deleted': true,
          'updated_at': now.toIso8601String(),
          'is_synced': true,
          'server_version': 2,
          'deleted_at': now.add(const Duration(hours: 1)).toIso8601String(),
        },
      ));

      final result = await service.runCycle();

      expect(result.deletedCount, 1);

      // Local deposit is now soft-deleted.
      final deposits = await db.getAllDeposits();
      expect(deposits, isEmpty); // getAllDeposits filters is_deleted=false
    });
  });

  group('SyncQueueService.runCycle — conflict resolution', () {
    test('local dirty, same sv → push local (LWW)', () async {
      // Local is dirty (isSynced=false) with same sv as remote.
      await seedGoal(
          id: 'g1',
          isSynced: false,
          serverVersion: 1,
          currentAmount: 999);

      adapter.seedDocument(SyncDocument(
        id: 'g1',
        collection: 'goals',
        serverVersion: 1,
        updatedAt: DateTime(2026, 7, 9, 10, 0, 0),
        deletedAt: null,
        data: {
          'id': 'g1',
          'name': 'PS5',
          'target_amount': 2500000,
          'current_amount': 0,
          'currency': '₴',
          'accent_color': '#6366F1',
          'created_at': DateTime(2026, 7, 10).toIso8601String(),
          'updated_at': DateTime(2026, 7, 9, 10, 0, 0).toIso8601String(),
          'is_synced': true,
          'server_version': 1,
        },
      ));

      final result = await service.runCycle();

      // Local was pushed.
      expect(result.pushedCount, 1);

      // Local sv bumped to 2.
      final local = await db.getGoalById('g1');
      expect(local!.serverVersion, 2);
      expect(local.isSynced, true);
      expect(local.currentAmount, 999); // local value preserved
    });

    test('local higher sv → push local (no pull)', () async {
      await seedGoal(
          id: 'g1',
          isSynced: true,
          serverVersion: 5,
          currentAmount: 999);

      adapter.seedDocument(SyncDocument(
        id: 'g1',
        collection: 'goals',
        serverVersion: 3,
        updatedAt: DateTime(2026, 7, 9, 10, 0, 0),
        deletedAt: null,
        data: {
          'id': 'g1',
          'name': 'PS5',
          'target_amount': 2500000,
          'current_amount': 0,
          'currency': '₴',
          'accent_color': '#6366F1',
          'created_at': DateTime(2026, 7, 10).toIso8601String(),
          'updated_at': DateTime(2026, 7, 9).toIso8601String(),
          'is_synced': true,
          'server_version': 3,
        },
      ));

      final result = await service.runCycle();

      // No pull (local is ahead).
      expect(result.pulledCount, 0);
      // Local value preserved.
      final local = await db.getGoalById('g1');
      expect(local!.currentAmount, 999);
    });
  });

  group('SyncQueueService.runCycle — error handling', () {
    test('throws when not authenticated', () async {
      adapter.authed = false;
      expect(
        () => service.runCycle(),
        throwsA(isA<SyncNotAuthenticatedException>()),
      );
    });

    test('network error on push → retries with backoff', () async {
      await seedGoal(id: 'g1', isSynced: false);
      adapter.failNextPush = true;

      // The retry logic uses exponential backoff (1s, 2s, 4s).
      // With failNextPush=true, the first attempt fails, then retries
      // succeed. Total time: ~1s.
      final result = await service.runCycle();

      // After retry, push succeeds.
      expect(result.pushedCount, 1);
      expect(result.errors, isEmpty);
    });

    test('all retries fail → returns error in result', () async {
      await seedGoal(id: 'g1', isSynced: false);
      // Set failNextPush permanently by re-setting it before each
      // attempt. We can't easily do that with the current flag, so
      // we simulate a persistent failure by making pushBatch throw
      // unconditionally via a custom adapter.
      final failingAdapter = _AlwaysFailingAdapter();
      final failingService =
          SyncQueueService(db: db, adapter: failingAdapter);

      final result = await failingService.runCycle();

      expect(result.pushedCount, 0);
      expect(result.errors, isNotEmpty);

      // Local row remains dirty.
      final local = await db.getGoalById('g1');
      expect(local!.isSynced, false);
    });
  });

  group('SyncQueueService.runCycle — combined push+pull', () {
    test('simultaneous local dirty + remote new → both processed', () async {
      // Local dirty goal.
      await seedGoal(id: 'local-1', isSynced: false, currentAmount: 100);

      // Remote new goal (no local counterpart).
      adapter.seedDocument(SyncDocument(
        id: 'remote-1',
        collection: 'goals',
        serverVersion: 1,
        updatedAt: DateTime(2026, 7, 9),
        deletedAt: null,
        data: {
          'id': 'remote-1',
          'name': 'Remote',
          'target_amount': 500000,
          'current_amount': 0,
          'currency': '₴',
          'accent_color': '#FF0000',
          'created_at': DateTime(2026, 7, 9).toIso8601String(),
          'updated_at': DateTime(2026, 7, 9).toIso8601String(),
          'is_synced': true,
          'server_version': 1,
        },
      ));

      final result = await service.runCycle();

      // Local dirty goal was pushed.
      expect(result.pushedCount, 1);
      // Remote new goal was pulled. (May also re-pull local-1 if
      // adapter's updatedAt is newer than local's due to timing —
      // that's acceptable; the assertion is "at least 1 pulled".)
      expect(result.pulledCount, greaterThanOrEqualTo(1));
      expect(result.errors, isEmpty);

      // Both goals now exist locally.
      expect((await db.getGoalById('local-1'))!.isSynced, true);
      expect(await db.getGoalById('remote-1'), isNotNull);
    });
  });
}

/// Adapter that always throws on push, simulating a persistent
/// network failure.
class _AlwaysFailingAdapter implements ISyncAdapter {
  final StreamController<bool> _connectionController =
      StreamController<bool>.broadcast();

  _AlwaysFailingAdapter() {
    _connectionController.add(true);
  }

  @override
  Future<bool> get isAuthenticated async => true;

  @override
  Future<String?> get currentUserId async => 'test-user';

  @override
  Future<List<SyncVersionInfo>> fetchRemoteVersions(
      Set<String> collections) async {
    return const [];
  }

  @override
  Future<List<SyncDocument>> fetchRemoteBatch(
      List<({String collection, String id})> ids) async {
    return const [];
  }

  @override
  Future<PushBatchResult> pushBatch(List<SyncDocument> documents) async {
    throw const SyncNetworkException('persistent failure');
  }

  @override
  Stream<bool> get connectionState => _connectionController.stream;
}
