/// Batch 14 — AR Piggy Bank domain (F32).
///
/// Abstract contract for AR 3D piggy bank visualization.
/// Implementations:
///   - [ArCorePiggyRenderer] (Android, scaffolded — needs arcore_flutter_plugin)
///   - [ArKitPiggyRenderer] (iOS, scaffolded — needs arkit_plugin)
///   - [LottiePiggyRenderer] (fallback — needs lottie package)
///   - [StubArPiggyRenderer] (tests — no platform deps)
///
/// Feature flag:
///   - `arPiggyEnabled` defaults to false. User enables in Settings.
///   - If AR is unavailable (device doesn't support), falls back to
///     Lottie 2D animation. If Lottie also unavailable, falls back
///     to static image.
library;

import 'dart:async';

/// AR availability check result.
enum ArAvailability {
  /// ARCore (Android) or ARKit (iOS) is installed and supported.
  available,

  /// Device doesn't support AR (no ARCore/ARKit, or too old).
  notSupported,

  /// AR is supported but not installed (user needs to install ARCore
  /// from Play Store). Android only.
  needsInstall,

  /// Feature is disabled by user (feature flag off).
  disabled,
}

/// AR piggy bank state — how full the 3D piggy is.
class ArPiggyState {
  /// Progress 0.0 to 1.0 (0 = empty, 1 = full).
  final double fillProgress;

  /// Number of coins to animate (0 = static, 1+ = coin drop animation).
  final int coinsToDrop;

  /// Current level (for visual effects — e.g. sparkle at level 10).
  final int level;

  /// Whether to show celebration effect (goal reached).
  final bool isCelebrating;

  const ArPiggyState({
    required this.fillProgress,
    this.coinsToDrop = 0,
    this.level = 1,
    this.isCelebrating = false,
  });

  static const initial = ArPiggyState(fillProgress: 0);

  ArPiggyState copyWith({
    double? fillProgress,
    int? coinsToDrop,
    int? level,
    bool? isCelebrating,
  }) {
    return ArPiggyState(
      fillProgress: fillProgress ?? this.fillProgress,
      coinsToDrop: coinsToDrop ?? this.coinsToDrop,
      level: level ?? this.level,
      isCelebrating: isCelebrating ?? this.isCelebrating,
    );
  }
}

/// Abstract contract for AR piggy bank rendering.
abstract class IArPiggyRenderer {
  /// Check AR availability on this device.
  Future<ArAvailability> checkAvailability();

  /// Initialize the AR session. Call before [render].
  /// Returns false if init failed (caller should fallback).
  Future<bool> init();

  /// Render the piggy bank with the given state.
  /// Called on every state change (deposit made, level up, etc.).
  void render(ArPiggyState state);

  /// Play a coin drop animation (triggered on deposit).
  void dropCoins(int count);

  /// Play celebration animation (triggered on goal completion).
  void celebrate();

  /// Release AR resources.
  Future<void> dispose();
}

/// Pure function: determine which renderer to use based on availability.
///
/// Priority:
///   1. AR (if available + enabled)
///   2. Lottie (if AR unavailable)
///   3. Static image (if Lottie unavailable)
enum RendererType { ar, lottie, staticImage }

/// Determines the best renderer type for the current device.
RendererType selectRenderer({
  required ArAvailability arAvailability,
  required bool lottieAvailable,
}) {
  if (arAvailability == ArAvailability.available) {
    return RendererType.ar;
  }
  if (lottieAvailable) {
    return RendererType.lottie;
  }
  return RendererType.staticImage;
}

/// Stub AR piggy renderer for tests.
class StubArPiggyRenderer implements IArPiggyRenderer {
  ArAvailability _availability = ArAvailability.available;
  bool _initialized = false;
  ArPiggyState? _lastState;
  int _dropCoinsCalls = 0;
  int _celebrateCalls = 0;

  @override
  Future<ArAvailability> checkAvailability() async => _availability;

  @override
  Future<bool> init() async {
    _initialized = true;
    return _availability == ArAvailability.available;
  }

  @override
  void render(ArPiggyState state) {
    _lastState = state;
  }

  @override
  void dropCoins(int count) {
    _dropCoinsCalls++;
  }

  @override
  void celebrate() {
    _celebrateCalls++;
  }

  @override
  Future<void> dispose() async {
    _initialized = false;
  }

  // ── Test helpers ──────────────────────────────────────────────────

  void setAvailability(ArAvailability a) => _availability = a;

  bool get wasInitialized => _initialized;
  ArPiggyState? get lastRenderedState => _lastState;
  int get dropCoinsCallCount => _dropCoinsCalls;
  int get celebrateCallCount => _celebrateCalls;
}
