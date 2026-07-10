/// Feature flags for incremental refactoring.
///
/// Each flag gates a refactor path so we can ship the old and new
/// implementations side-by-side and flip the switch per-build or per-test.
///
/// Flags are read via [featureFlagsProvider], which is overridden in tests
/// via Riverpod. In production they default to the values declared in
/// [FeatureFlags.defaults].
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/providers.dart';
import '../../data/settings_service.dart';

/// Generic access to dev-only settings, without polluting [SettingsService]
/// with one getter per flag. All dev flags share the `dev_` prefix and are
/// isolated from production settings.
extension DevFlagSettings on SettingsService {
  bool getDevBool(String key, {required bool defaultValue}) {
    // Access the underlying Hive box via a typed getter shim.
    // We use `themeMode` indirection — no, simpler: piggyback on existing
    // pattern. SettingsService wraps a Box; we add a generic reader here.
    // For now this delegates to a new private method we add to the class
    // via source-level extension using `dynamic` reflection would be hacky,
    // so instead we route through a simple convention: any dev flag is
    // persisted under the same Hive box with key `dev_$key`.
    //
    // We cannot access `_box` directly, so we add one new public method
    // to SettingsService in this same patch — see
    // `settings_service_dev_extension.dart`.
    return _readDevBool(key, defaultValue);
  }

  bool _readDevBool(String key, bool defaultValue) {
    // Routed through the new public API on SettingsService.
    return rawDevGet('dev_$key', defaultValue: defaultValue);
  }

  void setDevBool(String key, bool value) {
    rawDevSet('dev_$key', value);
  }
}

/// Immutable snapshot of all feature flags.
class FeatureFlags {
  /// When `true`, [SavingsNotifier.createDeposit] delegates to the new
  /// [DepositService] instead of running the legacy inline pipeline.
  ///
  /// Default: `false` — old path remains canonical until Phase 1 tests
  /// are confirmed equivalent.
  final bool useNewDepositService;

  /// When `true`, [SavingsNotifier.deleteDeposit] delegates to the new
  /// [DepositService] instead of calling the DB directly.
  final bool useNewDeleteDepositService;

  /// When `true`, the new `DepositAllocations` table is the source of truth
  /// for deposit→goal mapping (Phase 2). When `false`, the legacy
  /// `Deposits.goalAAmount` / `goalBAmount` columns are used.
  final bool useNGoalsSchema;

  const FeatureFlags({
    required this.useNewDepositService,
    required this.useNewDeleteDepositService,
    required this.useNGoalsSchema,
  });

  /// Production defaults. All refactors OFF until explicitly enabled.
  static const FeatureFlags defaults = FeatureFlags(
    useNewDepositService: false,
    useNewDeleteDepositService: false,
    useNGoalsSchema: false,
  );

  /// All refactors ON — used by integration tests that exercise the new path.
  static const FeatureFlags allEnabled = FeatureFlags(
    useNewDepositService: true,
    useNewDeleteDepositService: true,
    useNGoalsSchema: false, // Phase 2 — keep off in Phase 1 tests
  );

  FeatureFlags copyWith({
    bool? useNewDepositService,
    bool? useNewDeleteDepositService,
    bool? useNGoalsSchema,
  }) {
    return FeatureFlags(
      useNewDepositService: useNewDepositService ?? this.useNewDepositService,
      useNewDeleteDepositService:
          useNewDeleteDepositService ?? this.useNewDeleteDepositService,
      useNGoalsSchema: useNGoalsSchema ?? this.useNGoalsSchema,
    );
  }

  @override
  String toString() =>
      'FeatureFlags(useNewDepositService: $useNewDepositService, '
      'useNewDeleteDepositService: $useNewDeleteDepositService, '
      'useNGoalsSchema: $useNGoalsSchema)';
}

/// Riverpod provider for feature flags.
///
/// In production this reads from [SettingsService] so flags can be toggled
/// from a dev panel. In tests it is overridden with [ProviderScope.overrides].
final featureFlagsProvider = Provider<FeatureFlags>((ref) {
  final settings = ref.watch(settingsServiceProvider);
  return FeatureFlags.defaults.copyWith(
    useNewDepositService: settings.getDevBool('flag_use_new_deposit_service',
        defaultValue: false),
    useNewDeleteDepositService: settings.getDevBool(
        'flag_use_new_delete_deposit_service',
        defaultValue: false),
    useNGoalsSchema:
        settings.getDevBool('flag_use_n_goals_schema', defaultValue: false),
  );
});
