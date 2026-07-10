/// Batch 12 — Ghost Mode (F31).
///
/// Privacy toggle that hides all monetary amounts in the UI.
/// Activated by:
///   - Device shake (accelerometer) — requires sensors_plus
///   - Two-finger swipe up gesture
/// Deactivated by:
///   - Biometric authentication
///   - Repeating the activation gesture
///
/// State is persisted in flutter_secure_storage (Phase 5 infrastructure),
/// NOT in shared_preferences — so the toggle survives app restart but
/// is not readable without device unlock.
///
/// The provider exposes a [GhostModeState] that widgets observe via
/// Riverpod. When `isHidden` is true, all amount displays should
/// render '****' instead of the actual number.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../security/secure_storage_service.dart';
import '../security/stub_secure_storage_service.dart';
import '../security/security_providers.dart';

/// Ghost Mode state.
class GhostModeState {
  /// True when amounts should be hidden.
  final bool isHidden;

  /// How Ghost Mode was activated (for audit log / UI hint).
  final GhostModeTrigger? trigger;

  /// When it was activated (null if not active).
  final DateTime? activatedAt;

  const GhostModeState({
    required this.isHidden,
    this.trigger,
    this.activatedAt,
  });

  static const initial = GhostModeState(isHidden: false);

  GhostModeState copyWith({
    bool? isHidden,
    GhostModeTrigger? trigger,
    DateTime? activatedAt,
  }) {
    return GhostModeState(
      isHidden: isHidden ?? this.isHidden,
      trigger: trigger ?? this.trigger,
      activatedAt: activatedAt ?? this.activatedAt,
    );
  }
}

/// How Ghost Mode was triggered.
enum GhostModeTrigger {
  /// Device shake detected via accelerometer.
  shake,

  /// Two-finger swipe up gesture.
  gesture,

  /// Manual toggle from settings.
  manual,

  /// Biometric unlock restored visibility.
  biometric,
}

/// Notifier that manages Ghost Mode state.
class GhostModeNotifier extends StateNotifier<GhostModeState> {
  final ISecureStorageService _secureStorage;

  GhostModeNotifier(this._secureStorage) : super(GhostModeState.initial) {
    _loadPersistedState();
  }

  static const _storageKey = 'ghost_mode_active';

  /// Activate Ghost Mode (hide amounts).
  Future<void> activate(GhostModeTrigger trigger) async {
    state = GhostModeState(
      isHidden: true,
      trigger: trigger,
      activatedAt: DateTime.now(),
    );
    await _secureStorage.write(_storageKey, 'true');
  }

  /// Deactivate Ghost Mode (show amounts).
  /// Caller should verify biometric auth before calling this.
  Future<void> deactivate() async {
    state = GhostModeState(
      isHidden: false,
      trigger: GhostModeTrigger.biometric,
      activatedAt: null,
    );
    await _secureStorage.write(_storageKey, 'false');
  }

  /// Toggle Ghost Mode on/off.
  Future<void> toggle(GhostModeTrigger trigger) async {
    if (state.isHidden) {
      await deactivate();
    } else {
      await activate(trigger);
    }
  }

  /// Handle device shake event (from sensors_plus).
  /// Called by [ShakeDetectorService] when accelerometer threshold is exceeded.
  void onShakeDetected() {
    activate(GhostModeTrigger.shake);
  }

  /// Handle two-finger swipe up gesture.
  void onSwipeUpGesture() {
    activate(GhostModeTrigger.gesture);
  }

  /// Load persisted state from secure storage (on app start).
  Future<void> _loadPersistedState() async {
    final stored = await _secureStorage.read(_storageKey);
    if (stored == 'true') {
      state = GhostModeState(
        isHidden: true,
        trigger: GhostModeTrigger.manual,
        activatedAt: DateTime.now(),
      );
    }
  }
}

/// Riverpod provider for Ghost Mode state.
final ghostModeProvider =
    StateNotifierProvider<GhostModeNotifier, GhostModeState>((ref) {
  final secureStorage = ref.watch(secureStorageServiceProvider);
  return GhostModeNotifier(secureStorage);
});

/// Extension that makes it easy to format amounts based on Ghost Mode.
extension GhostModeFormatting on GhostModeState {
  /// Format an amount (in kopecks) for display. Returns '****' if
  /// Ghost Mode is active.
  String formatAmount(int kopecks) {
    if (isHidden) return '****';
    // Convert kopecks to UAH display string.
    final uah = (kopecks / 100).toStringAsFixed(2);
    return '$uah ₴';
  }
}
