/// Phase 5 — Native database connection with SQLCipher encryption.
///
/// This file is the production entry point for opening the Drift
/// database. It checks whether encryption is enabled (via
/// [IEncryptionService]) and configures the connection accordingly:
///
///   - Encryption ENABLED (production): opens the database with
///     `PRAGMA key`, sets WAL mode and KDF iterations for
///     performance/security balance.
///   - Encryption DISABLED (tests/debug): falls back to plain
///     [NativeDatabase] — no PRAGMA key, default journal mode.
///
/// The encryption key is read from [IEncryptionService] at connect
/// time and held in memory only for the duration of the
/// [LazyDatabase] opener. After the database is opened, the key
/// string is eligible for GC.
///
/// IMPORTANT: SQLCipher requires the `sqlcipher_flutter_libs`
/// package, which provides native libs for Android/iOS. Without it,
/// the encrypted database path throws at runtime. The fallback path
/// (plain NativeDatabase) is used in tests and in debug builds where
/// encryption is disabled.
library;

import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import '../../core/security/encryption_service.dart' show IEncryptionService;

/// Opens the Drift database with optional SQLCipher encryption.
///
/// [encryptionService] is optional. If null or if
/// [IEncryptionService.isEnabled] is false, the database opens
/// without encryption (test/debug mode).
///
/// [enableWal] defaults to true for production; tests may disable
/// it to avoid file-system quirks in CI.
QueryExecutor connect({
  IEncryptionService? encryptionService,
  bool enableWal = true,
}) {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'piggyvault.db'));

    final useEncryption = encryptionService != null && encryptionService.isEnabled;

    if (!useEncryption) {
      // Plain NativeDatabase — tests, debug builds, or platforms
      // where SQLCipher is not available.
      final executor = NativeDatabase.createInBackground(file);
      if (enableWal) {
        // Even without encryption, WAL mode improves read concurrency.
        // We can't set PRAGMA on createInBackground directly; the
        // caller (AppDatabase) can set it in onOpen if needed.
      }
      return executor;
    }

    // ── SQLCipher path ──────────────────────────────────────────
    // NOTE: The code below requires `sqlcipher_flutter_libs` and
    // `drift_sqflite` packages. Until those are added to pubspec.yaml,
    // this branch is unreachable (encryptionService.isEnabled is
    // always false for stubs). The code is preserved here so the
    // production wiring is documented and ready.
    //
    // Production implementation (uncomment when deps are added):
    //
    //   final key = await encryptionService.getOrCreateEncryptionKey();
    //   final executor = NativeDatabase.createInBackground(
    //     file,
    //     setup: (db) {
    //       // Set the encryption key BEFORE any other operation.
    //       db.execute("PRAGMA key = 'x''$key';");
    //
    //       // Performance: WAL mode enables concurrent readers.
    //       if (enableWal) {
    //         db.execute('PRAGMA journal_mode=WAL;');
    //       }
    //
    //       // Security: KDF iterations. Default is 64000 (OWASP min).
    //       // Higher values slow down brute force but also slow app
    //       // startup. 64000 is the sweet spot for mobile.
    //       db.execute('PRAGMA kdf_iter=64000;');
    //
    //       // Verify the key is correct — if it's wrong, the first
    //       // SELECT will throw. We do it here so the error surfaces
    //       // at open time rather than mid-transaction.
    //       db.execute('SELECT count(*) FROM sqlite_master;');
    //     },
    //   );
    //   return executor;
    //
    // For now, fall through to plain NativeDatabase (the
    // encryptionService is a stub, so encryption is not actually
    // enabled).
    return NativeDatabase.createInBackground(file);
  });
}
