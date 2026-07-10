/// Batch 13 — Profile Autofill Service tests.
///
/// Uses StubSecureStorageService (in-memory) + mock biometric
/// (always returns true unless configured otherwise).
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';
import 'package:piggyvault/core/services/profile_autofill_service.dart';
import 'package:piggyvault/core/services/biometric_service.dart';
import 'package:piggyvault/core/security/stub_secure_storage_service.dart';

void main() {
  late StubSecureStorageService secureStorage;
  late ProfileAutofillService service;

  setUp(() {
    secureStorage = StubSecureStorageService();
    service = ProfileAutofillService(
      secureStorage: secureStorage,
      biometric: _AlwaysTrueBiometric(),
    );
  });

  group('ProfileAutofillService — save + load', () {
    test('saveProfile writes all fields to secure storage', () async {
      const profile = AutofillProfile(
        fullName: 'Максим Петренко',
        email: 'max@example.com',
        deliveryAddress: 'Київ, вул. Хрещатик 1',
        phone: '+380501234567',
      );

      await service.saveProfile(profile);

      expect(await secureStorage.read('autofill_full_name'), 'Максим Петренко');
      expect(await secureStorage.read('autofill_email'), 'max@example.com');
      expect(await secureStorage.read('autofill_delivery_address'), 'Київ, вул. Хрещатик 1');
      expect(await secureStorage.read('autofill_phone'), '+380501234567');
    });

    test('loadProfile returns saved profile (with biometric)', () async {
      const profile = AutofillProfile(
        fullName: 'Олена',
        email: 'olena@test.com',
      );
      await service.saveProfile(profile);

      final loaded = await service.loadProfile();
      expect(loaded, isNotNull);
      expect(loaded!.fullName, 'Олена');
      expect(loaded.email, 'olena@test.com');
    });

    test('loadProfile returns null when no profile saved', () async {
      final loaded = await service.loadProfile();
      expect(loaded, isNull);
    });

    test('loadProfile with requireBiometric=false skips biometric', () async {
      const profile = AutofillProfile(fullName: 'Тест');
      await service.saveProfile(profile);

      final loaded = await service.loadProfile(requireBiometric: false);
      expect(loaded, isNotNull);
      expect(loaded!.fullName, 'Тест');
    });
  });

  group('ProfileAutofillService — biometric gate', () {
    test('loadProfile returns null when biometric fails', () async {
      const profile = AutofillProfile(fullName: 'Тест');
      await service.saveProfile(profile);

      // Replace with failing biometric.
      final failingService = ProfileAutofillService(
        secureStorage: secureStorage,
        biometric: _AlwaysFalseBiometric(),
      );

      final loaded = await failingService.loadProfile();
      expect(loaded, isNull);
    });

    test('saveProfile does NOT require biometric', () async {
      final failingService = ProfileAutofillService(
        secureStorage: secureStorage,
        biometric: _AlwaysFalseBiometric(),
      );

      // Save should succeed even with failing biometric.
      await failingService.saveProfile(const AutofillProfile(fullName: 'Тест'));
      expect(await secureStorage.read('autofill_full_name'), 'Тест');
    });
  });

  group('ProfileAutofillService — delete', () {
    test('deleteProfile removes all fields', () async {
      const profile = AutofillProfile(
        fullName: 'Ім\'я',
        email: 'email@test.com',
      );
      await service.saveProfile(profile);

      await service.deleteProfile();

      expect(await secureStorage.read('autofill_full_name'), isNull);
      expect(await secureStorage.read('autofill_email'), isNull);
    });

    test('hasProfile returns false after delete', () async {
      await service.saveProfile(const AutofillProfile(fullName: 'Тест'));
      expect(await service.hasProfile(), isTrue);

      await service.deleteProfile();
      expect(await service.hasProfile(), isFalse);
    });
  });

  group('ProfileAutofillService — hasProfile', () {
    test('returns false when nothing saved', () async {
      expect(await service.hasProfile(), isFalse);
    });

    test('returns true after saving', () async {
      await service.saveProfile(const AutofillProfile(fullName: 'Тест'));
      expect(await service.hasProfile(), isTrue);
    });

    test('returns false when only empty strings saved', () async {
      await service.saveProfile(const AutofillProfile(fullName: ''));
      expect(await service.hasProfile(), isFalse);
    });
  });

  group('ProfileAutofillService — isBiometricAvailable', () {
    test('returns true with _AlwaysTrueBiometric', () async {
      expect(await service.isBiometricAvailable(), isTrue);
    });

    test('returns false with _AlwaysFalseBiometric', () async {
      final failingService = ProfileAutofillService(
        secureStorage: secureStorage,
        biometric: _AlwaysFalseBiometric(),
      );
      expect(await failingService.isBiometricAvailable(), isFalse);
    });
  });

  group('AutofillProfile — data class', () {
    test('isEmpty returns true for empty profile', () {
      const profile = AutofillProfile();
      expect(profile.isEmpty, isTrue);
      expect(profile.isNotEmpty, isFalse);
    });

    test('isNotEmpty returns true for profile with data', () {
      const profile = AutofillProfile(fullName: 'Test');
      expect(profile.isNotEmpty, isTrue);
      expect(profile.isEmpty, isFalse);
    });

    test('copyWith merges correctly', () {
      const original = AutofillProfile(fullName: 'A');
      final updated = original.copyWith(email: 'b@test.com');
      expect(updated.fullName, 'A');
      expect(updated.email, 'b@test.com');
    });

    test('toJson / fromJson roundtrip', () {
      const original = AutofillProfile(
        fullName: 'Ім\'я',
        email: 'email@test.com',
        phone: '+380501234567',
      );
      final json = original.toJson();
      final restored = AutofillProfile.fromJson(json);
      expect(restored.fullName, 'Ім\'я');
      expect(restored.email, 'email@test.com');
      expect(restored.phone, '+380501234567');
      expect(restored.deliveryAddress, isNull);
    });

    test('toJson omits null/empty fields', () {
      const profile = AutofillProfile(fullName: 'Test', email: '');
      final json = profile.toJson();
      expect(json.containsKey('fullName'), isTrue);
      expect(json.containsKey('email'), isFalse);
    });
  });
}

/// Mock biometric that always returns true for auth.
class _AlwaysTrueBiometric implements BiometricService {
  @override
  Future<bool> authenticate({
    String reason = '',
    bool fallbackToPin = true,
  }) async => true;

  @override
  Future<bool> canEnable() async => true;

  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<List<BiometricType>> getAvailableBiometrics() async => const [];

  @override
  Future<String> getBiometricLabel() async => 'Biometric';
}

/// Mock biometric that always returns false for auth.
class _AlwaysFalseBiometric implements BiometricService {
  @override
  Future<bool> authenticate({
    String reason = '',
    bool fallbackToPin = true,
  }) async => false;

  @override
  Future<bool> canEnable() async => false;

  @override
  Future<bool> isAvailable() async => false;

  @override
  Future<List<BiometricType>> getAvailableBiometrics() async => const [];

  @override
  Future<String> getBiometricLabel() async => 'Biometric';
}
