/// Batch 12 — Ghost Mode provider tests.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:piggyvault/core/services/ghost_mode_provider.dart';
import 'package:piggyvault/core/security/stub_secure_storage_service.dart';

void main() {
  late StubSecureStorageService secureStorage;
  late GhostModeNotifier notifier;

  setUp(() {
    secureStorage = StubSecureStorageService();
    notifier = GhostModeNotifier(secureStorage);
  });

  group('GhostModeNotifier — activation', () {
    test('initial state is not hidden', () {
      expect(notifier.state.isHidden, isFalse);
    });

    test('activate(shake) sets isHidden=true', () async {
      await notifier.activate(GhostModeTrigger.shake);
      expect(notifier.state.isHidden, isTrue);
      expect(notifier.state.trigger, GhostModeTrigger.shake);
      expect(notifier.state.activatedAt, isNotNull);
    });

    test('activate(gesture) sets correct trigger', () async {
      await notifier.activate(GhostModeTrigger.gesture);
      expect(notifier.state.trigger, GhostModeTrigger.gesture);
    });

    test('deactivate sets isHidden=false', () async {
      await notifier.activate(GhostModeTrigger.manual);
      await notifier.deactivate();
      expect(notifier.state.isHidden, isFalse);
      expect(notifier.state.trigger, GhostModeTrigger.biometric);
    });

    test('toggle activates when inactive', () async {
      await notifier.toggle(GhostModeTrigger.manual);
      expect(notifier.state.isHidden, isTrue);
    });

    test('toggle deactivates when active', () async {
      await notifier.activate(GhostModeTrigger.manual);
      await notifier.toggle(GhostModeTrigger.manual);
      expect(notifier.state.isHidden, isFalse);
    });
  });

  group('GhostModeNotifier — event handlers', () {
    test('onShakeDetected activates Ghost Mode', () {
      notifier.onShakeDetected();
      expect(notifier.state.isHidden, isTrue);
      expect(notifier.state.trigger, GhostModeTrigger.shake);
    });

    test('onSwipeUpGesture activates Ghost Mode', () {
      notifier.onSwipeUpGesture();
      expect(notifier.state.isHidden, isTrue);
      expect(notifier.state.trigger, GhostModeTrigger.gesture);
    });
  });

  group('GhostModeNotifier — persistence', () {
    test('activate persists to secure storage', () async {
      await notifier.activate(GhostModeTrigger.manual);
      final stored = await secureStorage.read('ghost_mode_active');
      expect(stored, 'true');
    });

    test('deactivate persists false to secure storage', () async {
      await notifier.activate(GhostModeTrigger.manual);
      await notifier.deactivate();
      final stored = await secureStorage.read('ghost_mode_active');
      expect(stored, 'false');
    });

    test('loads persisted state on construction', () async {
      await secureStorage.write('ghost_mode_active', 'true');
      final newNotifier = GhostModeNotifier(secureStorage);
      // Wait for async _loadPersistedState.
      await Future.delayed(const Duration(milliseconds: 10));
      expect(newNotifier.state.isHidden, isTrue);
    });
  });

  group('GhostModeState — formatAmount', () {
    test('returns **** when hidden', () {
      const state = GhostModeState(isHidden: true);
      expect(state.formatAmount(250000), '****');
    });

    test('returns formatted amount when not hidden', () {
      const state = GhostModeState(isHidden: false);
      expect(state.formatAmount(250000), '2500.00 ₴');
    });

    test('handles zero amount', () {
      const state = GhostModeState(isHidden: false);
      expect(state.formatAmount(0), '0.00 ₴');
    });
  });
}
