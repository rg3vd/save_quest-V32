/// Phase 4 — Conflict resolution unit tests.
///
/// Pure-function tests for [resolveConflict], [resolveLocalOnly],
/// and [resolveRemoteOnly]. No I/O, no DB.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:piggyvault/core/domain/syncable_entity.dart';
import 'package:piggyvault/core/sync/conflict_resolver.dart';
import 'package:piggyvault/core/sync/sync_adapter.dart';

/// Minimal concrete implementation of [SyncableEntity] for testing.
class _TestEntity implements SyncableEntity {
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

  const _TestEntity({
    required this.id,
    required this.createdAt,
    required this.updatedAt,
    required this.isSynced,
    required this.serverVersion,
  });
}

SyncDocument _doc({
  required String id,
  required String collection,
  required int serverVersion,
  required DateTime updatedAt,
  DateTime? deletedAt,
}) {
  return SyncDocument(
    id: id,
    collection: collection,
    serverVersion: serverVersion,
    updatedAt: updatedAt,
    deletedAt: deletedAt,
    data: const {},
  );
}

void main() {
  final t1 = DateTime(2026, 7, 10, 10, 0, 0);
  final t2 = DateTime(2026, 7, 10, 11, 0, 0); // 1 hour later
  final t3 = DateTime(2026, 7, 10, 12, 0, 0); // 2 hours later

  group('resolveConflict — soft-delete precedence', () {
    test('remote soft-deleted, local synced → applyRemoteDelete', () {
      final local = _TestEntity(
        id: 'g1',
        createdAt: t1,
        updatedAt: t1,
        isSynced: true,
        serverVersion: 5,
      );
      final remote = _doc(
        id: 'g1',
        collection: 'goals',
        serverVersion: 5,
        updatedAt: t2,
        deletedAt: t2,
      );
      final decision = resolveConflict(local: local, remote: remote);
      expect(decision.action, ConflictResolution.applyRemoteDelete);
    });

    test('remote soft-deleted but local has higher sv → pushLocal', () {
      final local = _TestEntity(
        id: 'g1',
        createdAt: t1,
        updatedAt: t3,
        isSynced: false,
        serverVersion: 10,
      );
      final remote = _doc(
        id: 'g1',
        collection: 'goals',
        serverVersion: 5,
        updatedAt: t2,
        deletedAt: t2,
      );
      final decision = resolveConflict(local: local, remote: remote);
      expect(decision.action, ConflictResolution.pushLocal);
    });
  });

  group('resolveConflict — local dirty, remote unchanged', () {
    test('local isSynced=false, same sv → pushLocal', () {
      final local = _TestEntity(
        id: 'g1',
        createdAt: t1,
        updatedAt: t2,
        isSynced: false,
        serverVersion: 5,
      );
      final remote = _doc(
        id: 'g1',
        collection: 'goals',
        serverVersion: 5,
        updatedAt: t1,
      );
      final decision = resolveConflict(local: local, remote: remote);
      expect(decision.action, ConflictResolution.pushLocal);
      expect(decision.reason, contains('unsynced'));
    });

    test('local isSynced=true, same sv, same timestamp → noAction', () {
      final local = _TestEntity(
        id: 'g1',
        createdAt: t1,
        updatedAt: t1,
        isSynced: true,
        serverVersion: 5,
      );
      final remote = _doc(
        id: 'g1',
        collection: 'goals',
        serverVersion: 5,
        updatedAt: t1,
      );
      final decision = resolveConflict(local: local, remote: remote);
      expect(decision.action, ConflictResolution.noAction);
    });
  });

  group('resolveConflict — server version differs', () {
    test('local sv > remote sv → pushLocal', () {
      final local = _TestEntity(
        id: 'g1',
        createdAt: t1,
        updatedAt: t1,
        isSynced: true,
        serverVersion: 10,
      );
      final remote = _doc(
        id: 'g1',
        collection: 'goals',
        serverVersion: 5,
        updatedAt: t1,
      );
      final decision = resolveConflict(local: local, remote: remote);
      expect(decision.action, ConflictResolution.pushLocal);
    });

    test('remote sv > local sv → pullRemote', () {
      final local = _TestEntity(
        id: 'g1',
        createdAt: t1,
        updatedAt: t1,
        isSynced: true,
        serverVersion: 5,
      );
      final remote = _doc(
        id: 'g1',
        collection: 'goals',
        serverVersion: 10,
        updatedAt: t2,
      );
      final decision = resolveConflict(local: local, remote: remote);
      expect(decision.action, ConflictResolution.pullRemote);
    });
  });

  group('resolveConflict — same sv, different timestamps (LWW)', () {
    test('local updatedAt newer → pushLocal', () {
      final local = _TestEntity(
        id: 'g1',
        createdAt: t1,
        updatedAt: t2,
        isSynced: false,
        serverVersion: 5,
      );
      final remote = _doc(
        id: 'g1',
        collection: 'goals',
        serverVersion: 5,
        updatedAt: t1,
      );
      // Note: rule 2 (local dirty, same sv) fires first → pushLocal.
      final decision = resolveConflict(local: local, remote: remote);
      expect(decision.action, ConflictResolution.pushLocal);
    });

    test('local synced, remote updatedAt newer → pullRemote', () {
      final local = _TestEntity(
        id: 'g1',
        createdAt: t1,
        updatedAt: t1,
        isSynced: true,
        serverVersion: 5,
      );
      final remote = _doc(
        id: 'g1',
        collection: 'goals',
        serverVersion: 5,
        updatedAt: t2,
      );
      final decision = resolveConflict(local: local, remote: remote);
      expect(decision.action, ConflictResolution.pullRemote);
      expect(decision.reason, contains('LWW'));
    });

    test('local synced, local updatedAt newer → pushLocal', () {
      final local = _TestEntity(
        id: 'g1',
        createdAt: t1,
        updatedAt: t2,
        isSynced: true,
        serverVersion: 5,
      );
      final remote = _doc(
        id: 'g1',
        collection: 'goals',
        serverVersion: 5,
        updatedAt: t1,
      );
      final decision = resolveConflict(local: local, remote: remote);
      expect(decision.action, ConflictResolution.pushLocal);
      expect(decision.reason, contains('LWW'));
    });
  });

  group('resolveLocalOnly', () {
    test('dirty local → pushLocal', () {
      final local = _TestEntity(
        id: 'g1',
        createdAt: t1,
        updatedAt: t1,
        isSynced: false,
        serverVersion: 0,
      );
      final decision = resolveLocalOnly(local: local);
      expect(decision.action, ConflictResolution.pushLocal);
    });

    test('synced local (stale) → noAction', () {
      final local = _TestEntity(
        id: 'g1',
        createdAt: t1,
        updatedAt: t1,
        isSynced: true,
        serverVersion: 5,
      );
      final decision = resolveLocalOnly(local: local);
      expect(decision.action, ConflictResolution.noAction);
    });
  });

  group('resolveRemoteOnly', () {
    test('new remote entity → pullRemote', () {
      final remote = _doc(
        id: 'g1',
        collection: 'goals',
        serverVersion: 3,
        updatedAt: t1,
      );
      final decision = resolveRemoteOnly(remote: remote);
      expect(decision.action, ConflictResolution.pullRemote);
    });

    test('remote-only deleted → noAction', () {
      final remote = _doc(
        id: 'g1',
        collection: 'goals',
        serverVersion: 3,
        updatedAt: t1,
        deletedAt: t2,
      );
      final decision = resolveRemoteOnly(remote: remote);
      expect(decision.action, ConflictResolution.noAction);
    });
  });

  group('SyncStatus extension', () {
    test('pending: not synced, sv=0', () {
      final e = _TestEntity(
        id: 'g1',
        createdAt: t1,
        updatedAt: t1,
        isSynced: false,
        serverVersion: 0,
      );
      expect(e.syncStatus, SyncStatus.pending);
    });

    test('dirty: not synced, sv>0', () {
      final e = _TestEntity(
        id: 'g1',
        createdAt: t1,
        updatedAt: t1,
        isSynced: false,
        serverVersion: 5,
      );
      expect(e.syncStatus, SyncStatus.dirty);
    });

    test('synced: synced, any sv', () {
      final e = _TestEntity(
        id: 'g1',
        createdAt: t1,
        updatedAt: t1,
        isSynced: true,
        serverVersion: 5,
      );
      expect(e.syncStatus, SyncStatus.synced);
    });
  });
}
