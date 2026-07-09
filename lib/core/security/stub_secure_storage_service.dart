/// Phase 5 — Stub implementation of [ISecureStorageService] for tests.
///
/// In-memory map; no persistence across app restarts. Use only in
/// tests and debug builds.
library;

import 'secure_storage_service.dart';

class StubSecureStorageService implements ISecureStorageService {
  final Map<String, String> _store = {};

  @override
  bool get isEnabled => false;

  @override
  Future<String?> read(String key) async => _store[key];

  @override
  Future<void> write(String key, String value) async {
    _store[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    _store.remove(key);
  }

  /// Test helper: clears all secrets between tests.
  void clear() => _store.clear();

  /// Test helper: pre-seed a secret.
  void seed(String key, String value) => _store[key] = value;

  /// Test helper: inspect the number of stored secrets.
  int get length => _store.length;
}
