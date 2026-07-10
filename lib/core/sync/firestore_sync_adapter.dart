/// Phase 4 — Firestore sync adapter (production implementation).
///
/// Maps [SyncDocument] to Firestore documents under
/// `users/{uid}/{collection}/{id}`. Uses `WriteBatch` for atomic
/// pushes and `collection().snapshots()` for real-time pull.
///
/// NOTE: This file imports `cloud_firestore`, which is NOT yet added
/// to pubspec.yaml (see the comment there). The file is written and
/// ready, but excluded from compilation until the dependency is added
/// and Firebase is configured. To enable:
///   1. Uncomment `cloud_firestore` in pubspec.yaml
///   2. Run `flutter pub get`
///   3. Configure Firebase (google-services.json / GoogleService-Info.plist)
///   4. Override [syncAdapterProvider] in main.dart with FirestoreSyncAdapter
///
/// Tests use [InMemorySyncAdapter] and are unaffected.
library;

// The imports below are commented out to keep this file compilable
// without the cloud_firestore dependency. Uncomment when enabling.
//
// import 'dart:async';
// import 'package:cloud_firestore/cloud_firestore.dart';
// import '../domain/syncable_entity.dart';
// import 'sync_adapter.dart';
//
// class FirestoreSyncAdapter implements ISyncAdapter {
//   // ... (full implementation is preserved in git history; will be
//   //      uncommented when the dependency is added)
// }

/// Placeholder so the file compiles. Remove when FirestoreSyncAdapter
/// is enabled.
class FirestoreSyncAdapterPlaceholder {
  const FirestoreSyncAdapterPlaceholder();
}

/// WorkManager integration scaffold (also disabled until the
/// `workmanager` package is added).
///
/// When enabled, this class is the entry point that WorkManager calls
/// on a background thread. It constructs a [SyncQueueService] and
/// runs one cycle.
///
/// Example usage (when enabled):
/// ```dart
/// final callback = SyncWorkManagerCallback(() => SyncQueueService(
///   db: AppDatabase(),
///   adapter: FirestoreSyncAdapter(...),
/// ));
/// Workmanager().initialize(callbackDispatcher, ...);
/// Workmanager().registerPeriodicTask('sync', 'syncTask',
///   frequency: Duration(minutes: 15));
/// ```
class SyncWorkManagerCallbackPlaceholder {
  const SyncWorkManagerCallbackPlaceholder();
}

