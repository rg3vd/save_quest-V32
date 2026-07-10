import 'package:flutter_test/flutter_test.dart';
import 'package:piggyvault/core/services/gamification/streak_service.dart';

void main() {
  const service = StreakService();

  // Use a fixed "now" so streak math is deterministic.
  final today = DateTime(2026, 7, 10);

  group('StreakService.calculateStreak', () {
    test('first-ever deposit → streak = 1', () {
      final result = service.calculateStreak(
        lastDepositDate: null,
        currentStreak: 0,
        maxStreak: 0,
        freezeTokens: 0,
        now: today,
      );
      expect(result['streak'], 1);
      expect(result['maxStreak'], 1);
      expect(result['freezeUsed'], false);
      expect(result['freezeTokens'], 0);
    });

    test('deposit same day → no change', () {
      final result = service.calculateStreak(
        lastDepositDate: today,
        currentStreak: 5,
        maxStreak: 7,
        freezeTokens: 2,
        now: today,
      );
      expect(result['streak'], 5);
      expect(result['maxStreak'], 7);
      expect(result['freezeUsed'], false);
    });

    test('deposit next day → streak + 1', () {
      final yesterday = today.subtract(const Duration(days: 1));
      final result = service.calculateStreak(
        lastDepositDate: yesterday,
        currentStreak: 5,
        maxStreak: 5,
        freezeTokens: 0,
        now: today,
      );
      expect(result['streak'], 6);
      expect(result['maxStreak'], 6);
      expect(result['freezeUsed'], false);
    });

    test('2-day gap with no freeze → reset to 1', () {
      final twoDaysAgo = today.subtract(const Duration(days: 2));
      final result = service.calculateStreak(
        lastDepositDate: twoDaysAgo,
        currentStreak: 5,
        maxStreak: 7,
        freezeTokens: 0,
        now: today,
      );
      expect(result['streak'], 1);
      expect(result['maxStreak'], 7); // unchanged
      expect(result['freezeUsed'], false);
    });

    test('2-day gap with freeze token → consume token, preserve streak', () {
      final twoDaysAgo = today.subtract(const Duration(days: 2));
      final result = service.calculateStreak(
        lastDepositDate: twoDaysAgo,
        currentStreak: 5,
        maxStreak: 5,
        freezeTokens: 1,
        now: today,
      );
      expect(result['streak'], 6); // preserved+1
      expect(result['freezeUsed'], true);
      expect(result['freezeTokens'], 0); // consumed
    });

    test('2-day gap with freeze token AND resilience_shield → do NOT consume', () {
      final twoDaysAgo = today.subtract(const Duration(days: 2));
      final result = service.calculateStreak(
        lastDepositDate: twoDaysAgo,
        currentStreak: 5,
        maxStreak: 5,
        freezeTokens: 1,
        unlockedSkillIds: const {'resilience_shield'},
        now: today,
      );
      expect(result['streak'], 6);
      expect(result['freezeUsed'], true);
      expect(result['freezeTokens'], 1); // NOT consumed
    });

    test('shield activates even with freezeTokens = 0 (free preservation)', () {
      // Legacy behavior: resilience_shield grants ONE free streak
      // preservation even when the user has no freeze tokens. The
      // shield takes precedence over token consumption.
      final twoDaysAgo = today.subtract(const Duration(days: 2));
      final result = service.calculateStreak(
        lastDepositDate: twoDaysAgo,
        currentStreak: 5,
        maxStreak: 5,
        freezeTokens: 0,
        unlockedSkillIds: const {'resilience_shield'},
        now: today,
      );
      expect(result['streak'], 6); // preserved + 1
      expect(result['freezeUsed'], true);
      expect(result['freezeTokens'], 0); // NOT consumed (nothing to consume)
    });

    test('maxStreak updates when new streak exceeds it', () {
      final yesterday = today.subtract(const Duration(days: 1));
      final result = service.calculateStreak(
        lastDepositDate: yesterday,
        currentStreak: 10,
        maxStreak: 5,
        freezeTokens: 0,
        now: today,
      );
      expect(result['streak'], 11);
      expect(result['maxStreak'], 11);
    });
  });

  group('Const instance equivalence', () {
    test('two const instances behave identically', () {
      const a = StreakService();
      const b = StreakService();
      final r1 = a.calculateStreak(
        lastDepositDate: today.subtract(const Duration(days: 1)),
        currentStreak: 3,
        maxStreak: 3,
        freezeTokens: 0,
        now: today,
      );
      final r2 = b.calculateStreak(
        lastDepositDate: today.subtract(const Duration(days: 1)),
        currentStreak: 3,
        maxStreak: 3,
        freezeTokens: 0,
        now: today,
      );
      expect(r1['streak'], r2['streak']);
      expect(r1['freezeUsed'], r2['freezeUsed']);
    });
  });
}
