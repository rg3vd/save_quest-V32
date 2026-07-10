/// Batch 13 — Profile Autofill Service (F04).
///
/// Stores user's contact information (name, email, delivery address)
/// in flutter_secure_storage for quick autofill in forms.
///
/// Security:
///   - Data is stored ONLY in secure storage (Keystore/Keychain),
///     never in Hive or shared_preferences.
///   - Reading data requires biometric authentication.
///   - Writing data does NOT require biometric (user is already
///     typing the data, so they're authenticated by presence).
///   - NO passwords, tokens, or financial credentials are stored.
///     Only contact info for form convenience.
///
/// Privacy:
///   - Data never leaves the device.
///   - Data is NOT included in backups (secure storage is excluded
///     from iCloud/Google backup by default).
///   - Data is wiped when the app is uninstalled.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../security/secure_storage_service.dart';
import '../security/security_providers.dart';
import 'biometric_service.dart';

/// User's contact profile for autofill.
class AutofillProfile {
  /// Full name (e.g. "Максим Петренко").
  final String? fullName;

  /// Email address (e.g. "max@example.com").
  final String? email;

  /// Delivery address (e.g. "Київ, вул. Хрещатик 1, кв 5").
  final String? deliveryAddress;

  /// Phone number (e.g. "+380501234567").
  final String? phone;

  const AutofillProfile({
    this.fullName,
    this.email,
    this.deliveryAddress,
    this.phone,
  });

  /// True if at least one field is set.
  bool get isNotEmpty =>
      (fullName?.isNotEmpty ?? false) ||
      (email?.isNotEmpty ?? false) ||
      (deliveryAddress?.isNotEmpty ?? false) ||
      (phone?.isNotEmpty ?? false);

  /// True if all fields are empty.
  bool get isEmpty => !isNotEmpty;

  AutofillProfile copyWith({
    String? fullName,
    String? email,
    String? deliveryAddress,
    String? phone,
  }) {
    return AutofillProfile(
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      deliveryAddress: deliveryAddress ?? this.deliveryAddress,
      phone: phone ?? this.phone,
    );
  }

  Map<String, String> toJson() => {
        if (fullName != null && fullName!.isNotEmpty) 'fullName': fullName!,
        if (email != null && email!.isNotEmpty) 'email': email!,
        if (deliveryAddress != null && deliveryAddress!.isNotEmpty)
          'deliveryAddress': deliveryAddress!,
        if (phone != null && phone!.isNotEmpty) 'phone': phone!,
      };

  factory AutofillProfile.fromJson(Map<String, String> json) {
    return AutofillProfile(
      fullName: json['fullName'],
      email: json['email'],
      deliveryAddress: json['deliveryAddress'],
      phone: json['phone'],
    );
  }
}

/// Abstract contract for the autofill service.
///
/// Implementations:
///   - [ProfileAutofillService] (production): uses ISecureStorageService
///     + BiometricService.
///   - Tests inject mock secure storage + mock biometric.
abstract class IProfileAutofillService {
  /// Whether the user has saved any autofill data.
  Future<bool> hasProfile();

  /// Save the profile to secure storage.
  /// Does NOT require biometric — user is actively entering data.
  Future<void> saveProfile(AutofillProfile profile);

  /// Load the profile from secure storage.
  /// REQUIRES biometric authentication. Returns null if auth fails
  /// or no profile is saved.
  Future<AutofillProfile?> loadProfile({bool requireBiometric = true});

  /// Delete all stored autofill data.
  Future<void> deleteProfile();

  /// Whether biometric is available on this device.
  Future<bool> isBiometricAvailable();
}

/// Well-known storage keys.
class _AutofillKeys {
  static const fullName = 'autofill_full_name';
  static const email = 'autofill_email';
  static const deliveryAddress = 'autofill_delivery_address';
  static const phone = 'autofill_phone';

  const _AutofillKeys._();
}

class ProfileAutofillService implements IProfileAutofillService {
  final ISecureStorageService _secureStorage;
  final BiometricService _biometric;

  ProfileAutofillService({
    required ISecureStorageService secureStorage,
    BiometricService? biometric,
  })  : _secureStorage = secureStorage,
        _biometric = biometric ?? BiometricService();

  @override
  Future<bool> hasProfile() async {
    final name = await _secureStorage.read(_AutofillKeys.fullName);
    final email = await _secureStorage.read(_AutofillKeys.email);
    return (name?.isNotEmpty ?? false) || (email?.isNotEmpty ?? false);
  }

  @override
  Future<void> saveProfile(AutofillProfile profile) async {
    // Write each field individually (secure storage is key-value).
    if (profile.fullName != null && profile.fullName!.isNotEmpty) {
      await _secureStorage.write(_AutofillKeys.fullName, profile.fullName!);
    } else {
      await _secureStorage.delete(_AutofillKeys.fullName);
    }

    if (profile.email != null && profile.email!.isNotEmpty) {
      await _secureStorage.write(_AutofillKeys.email, profile.email!);
    } else {
      await _secureStorage.delete(_AutofillKeys.email);
    }

    if (profile.deliveryAddress != null && profile.deliveryAddress!.isNotEmpty) {
      await _secureStorage.write(
          _AutofillKeys.deliveryAddress, profile.deliveryAddress!);
    } else {
      await _secureStorage.delete(_AutofillKeys.deliveryAddress);
    }

    if (profile.phone != null && profile.phone!.isNotEmpty) {
      await _secureStorage.write(_AutofillKeys.phone, profile.phone!);
    } else {
      await _secureStorage.delete(_AutofillKeys.phone);
    }
  }

  @override
  Future<AutofillProfile?> loadProfile({
    bool requireBiometric = true,
  }) async {
    // Biometric gate: require authentication before reading.
    if (requireBiometric) {
      final authed = await _biometric.authenticate(
        reason: 'Автентифікуйтеся для доступу до даних автозаповнення',
      );
      if (!authed) return null;
    }

    final fullName = await _secureStorage.read(_AutofillKeys.fullName);
    final email = await _secureStorage.read(_AutofillKeys.email);
    final deliveryAddress = await _secureStorage.read(_AutofillKeys.deliveryAddress);
    final phone = await _secureStorage.read(_AutofillKeys.phone);

    final profile = AutofillProfile(
      fullName: fullName,
      email: email,
      deliveryAddress: deliveryAddress,
      phone: phone,
    );

    if (profile.isEmpty) return null;
    return profile;
  }

  @override
  Future<void> deleteProfile() async {
    await _secureStorage.delete(_AutofillKeys.fullName);
    await _secureStorage.delete(_AutofillKeys.email);
    await _secureStorage.delete(_AutofillKeys.deliveryAddress);
    await _secureStorage.delete(_AutofillKeys.phone);
  }

  @override
  Future<bool> isBiometricAvailable() async {
    return _biometric.canEnable();
  }
}

/// Riverpod provider for [ProfileAutofillService].
final profileAutofillServiceProvider = Provider<IProfileAutofillService>((ref) {
  final secureStorage = ref.watch(secureStorageServiceProvider);
  return ProfileAutofillService(secureStorage: secureStorage);
});
