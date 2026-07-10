/// Phase 4 — Sync status provider for UI.
///
/// Exposes a single [SyncStatus] stream that the UI can listen to
/// for indicators (Online/Offline/Syncing/Error). Wraps the
/// [SyncQueueService] and tracks per-cycle results.
library;

import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/providers.dart';
import 'in_memory_sync_adapter.dart';
import 'sync_adapter.dart';
import 'sync_queue_service.dart';

/// UI-facing sync status.
enum SyncStatus {
  /// Not yet attempted (initial state).
  idle,

  /// Currently pushing or pulling.
  syncing,

  /// Last cycle succeeded.
  synced,

  /// Last cycle failed (network error, auth error, etc.).
  error,

  /// Adapter reports no connection.
  offline,

  /// User not authenticated.
  notAuthenticated,
}

/// Snapshot of the latest sync state for the UI.
class SyncState {
  final SyncStatus status;
  final DateTime? lastSyncedAt;
  final int? lastPushedCount;
  final int? lastPulledCount;
  final String? errorMessage;

  const SyncState({
    required this.status,
    this.lastSyncedAt,
    this.lastPushedCount,
    this.lastPulledCount,
    this.errorMessage,
  });

  static const initial = SyncState(status: SyncStatus.idle);

  SyncState copyWith({
    SyncStatus? status,
    DateTime? lastSyncedAt,
    int? lastPushedCount,
    int? lastPulledCount,
    String? errorMessage,
  }) {
    return SyncState(
      status: status ?? this.status,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      lastPushedCount: lastPushedCount ?? this.lastPushedCount,
      lastPulledCount: lastPulledCount ?? this.lastPulledCount,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }
}

/// StateNotifier that exposes [SyncState] and triggers sync cycles.
class SyncNotifier extends StateNotifier<SyncState> {
  final SyncQueueService _service;
  final ISyncAdapter _adapter;
  StreamSubscription<bool>? _connectionSub;
  Timer? _periodicTimer;

  SyncNotifier(this._service, this._adapter) : super(SyncState.initial) {
    // Listen to connection state changes.
    _connectionSub = _adapter.connectionState.listen((online) {
      if (!online) {
        state = state.copyWith(status: SyncStatus.offline);
      } else if (state.status == SyncStatus.offline) {
        // Came back online — trigger immediate sync.
        _runCycleSafely();
      }
    });
  }

  /// Manually trigger a full sync cycle (push + pull).
  Future<void> runCycle() async => _runCycleSafely();

  /// Start periodic sync every [interval]. Default: 15 minutes
  /// (WorkManager's minimum periodic interval on Android).
  void startPeriodic({Duration interval = const Duration(minutes: 15)}) {
    _periodicTimer?.cancel();
    _periodicTimer = Timer.periodic(interval, (_) => _runCycleSafely());
  }

  /// Stop periodic sync.
  void stopPeriodic() {
    _periodicTimer?.cancel();
    _periodicTimer = null;
  }

  Future<void> _runCycleSafely() async {
    final authed = await _adapter.isAuthenticated;
    if (!authed) {
      state = state.copyWith(
          status: SyncStatus.notAuthenticated,
          errorMessage: 'User not authenticated');
      return;
    }

    final online = await _adapter.connectionState.first;
    if (!online) {
      state = state.copyWith(status: SyncStatus.offline);
      return;
    }

    state = state.copyWith(status: SyncStatus.syncing, errorMessage: null);

    try {
      final result = await _service.runCycle();
      if (result.errors.isEmpty) {
        state = SyncState(
          status: SyncStatus.synced,
          lastSyncedAt: DateTime.now(),
          lastPushedCount: result.pushedCount,
          lastPulledCount: result.pulledCount,
        );
      } else {
        state = state.copyWith(
          status: SyncStatus.error,
          errorMessage: result.errors.join('; '),
          lastSyncedAt: DateTime.now(),
        );
      }
    } catch (e) {
      state = state.copyWith(
        status: SyncStatus.error,
        errorMessage: e.toString(),
      );
    }
  }

  @override
  void dispose() {
    _connectionSub?.cancel();
    _periodicTimer?.cancel();
    super.dispose();
  }
}

/// Riverpod provider for the sync adapter.
///
/// In production, override this with [FirestoreSyncAdapter]. In tests,
/// override with [InMemorySyncAdapter].
final syncAdapterProvider = Provider<ISyncAdapter>((ref) {
  throw UnimplementedError(
      'syncAdapterProvider must be overridden in ProviderScope');
});

/// Riverpod provider for [SyncQueueService].
final syncQueueServiceProvider = Provider<SyncQueueService>((ref) {
  final db = ref.watch(databaseProvider);
  final adapter = ref.watch(syncAdapterProvider);
  return SyncQueueService(db: db, adapter: adapter);
});

/// Riverpod provider for [SyncNotifier] — the UI-facing state.
final syncNotifierProvider =
    StateNotifierProvider<SyncNotifier, SyncState>((ref) {
  final service = ref.watch(syncQueueServiceProvider);
  final adapter = ref.watch(syncAdapterProvider);
  return SyncNotifier(service, adapter);
});
