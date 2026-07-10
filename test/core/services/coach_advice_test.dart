/// Batch 13 — Pattern Analyzer + Coach Advice Generator tests.
///
/// Pure-function tests — no I/O, no mocks, no network.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:piggyvault/core/services/pattern_analyzer_service.dart';
import 'package:piggyvault/core/services/coach_advice_generator.dart';
import 'package:piggyvault/data/database.dart';

void main() {
  const analyzer = PatternAnalyzerService();
  const coach = CoachAdviceGenerator();

  Deposit makeDeposit({
    required String id,
    required int amount,
    required DateTime createdAt,
    int? goalAAmount,
    int? goalBAmount,
  }) {
    return Deposit(
      id: id,
      amount: amount,
      goalAAmount: goalAAmount,
      goalBAmount: goalBAmount,
      note: null,
      createdAt: createdAt,
      isDeleted: false,
      updatedAt: createdAt,
      isSynced: false,
      serverVersion: 0,
    );
  }

  UserProfile makeProfile({int streak = 0}) {
    return UserProfile(
      id: 'test-user',
      xp: 0,
      level: 1,
      streakCount: streak,
      maxStreak: streak,
      freezeTokens: 0,
      skillPoints: 0,
      playerClass: null,
      currentTheme: 'default',
      avatarConfig: null,
      penaltyBalance: 0,
      hackerXp: 0,
      magnateXp: 0,
      resilienceXp: 0,
      lastBonusClaimDate: null,
      bonusStreak: 0,
      crystalsBalance: 0,
      lastDepositDate: null,
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 1, 1),
      isSynced: false,
      serverVersion: 0,
    );
  }

  final now = DateTime(2026, 7, 10, 12, 0);

  group('PatternAnalyzerService — empty deposits', () {
    test('returns all-zero pattern for no deposits', () {
      final pattern = analyzer.analyze(
        deposits: const [],
        profile: makeProfile(),
        now: now,
      );
      expect(pattern.totalDeposits, 0);
      expect(pattern.totalSavedCents, 0);
      expect(pattern.avgDepositCents, 0);
      expect(pattern.isNewSaver, isTrue);
      expect(pattern.consistencyScore, 0);
      expect(pattern.streakTrend, StreakTrend.inactive);
      expect(pattern.daysSinceLastDeposit, 999);
    });
  });

  group('PatternAnalyzerService — single deposit', () {
    test('correctly calculates avg + total', () {
      final deposits = [
        makeDeposit(id: 'd1', amount: 50000, createdAt: now.subtract(const Duration(days: 1))),
      ];
      final pattern = analyzer.analyze(
        deposits: deposits,
        profile: makeProfile(streak: 1),
        now: now,
      );
      expect(pattern.totalDeposits, 1);
      expect(pattern.totalSavedCents, 50000);
      expect(pattern.avgDepositCents, 50000);
      expect(pattern.medianDepositCents, 50000);
      expect(pattern.maxDepositCents, 50000);
      expect(pattern.minDepositCents, 50000);
      expect(pattern.isNewSaver, isTrue);
      expect(pattern.daysSinceLastDeposit, 1);
    });
  });

  group('PatternAnalyzerService — multiple deposits', () {
    test('calculates avg, median, total', () {
      final deposits = [
        makeDeposit(id: 'd1', amount: 10000, createdAt: DateTime(2026, 7, 1)),
        makeDeposit(id: 'd2', amount: 20000, createdAt: DateTime(2026, 7, 3)),
        makeDeposit(id: 'd3', amount: 30000, createdAt: DateTime(2026, 7, 5)),
        makeDeposit(id: 'd4', amount: 40000, createdAt: DateTime(2026, 7, 7)),
      ];
      final pattern = analyzer.analyze(
        deposits: deposits,
        profile: makeProfile(streak: 7),
        now: now,
      );
      expect(pattern.totalDeposits, 4);
      expect(pattern.totalSavedCents, 100000);
      expect(pattern.avgDepositCents, 25000);
      expect(pattern.medianDepositCents, 25000); // (20000+30000)/2
      expect(pattern.maxDepositCents, 40000);
      expect(pattern.minDepositCents, 10000);
      expect(pattern.isNewSaver, isFalse);
    });

    test('calculates depositsPerWeek', () {
      final deposits = [
        makeDeposit(id: 'd1', amount: 10000, createdAt: now.subtract(const Duration(days: 14))),
        makeDeposit(id: 'd2', amount: 10000, createdAt: now.subtract(const Duration(days: 7))),
        makeDeposit(id: 'd3', amount: 10000, createdAt: now.subtract(const Duration(days: 1))),
      ];
      final pattern = analyzer.analyze(
        deposits: deposits,
        profile: makeProfile(streak: 3),
        now: now,
      );
      // 3 deposits over 2 weeks = 1.5/week.
      expect(pattern.depositsPerWeek, closeTo(1.5, 0.1));
    });

    test('calculates avgDaysBetweenDeposits', () {
      final deposits = [
        makeDeposit(id: 'd1', amount: 10000, createdAt: DateTime(2026, 7, 1)),
        makeDeposit(id: 'd2', amount: 10000, createdAt: DateTime(2026, 7, 4)),
        makeDeposit(id: 'd3', amount: 10000, createdAt: DateTime(2026, 7, 7)),
      ];
      final pattern = analyzer.analyze(
        deposits: deposits,
        profile: makeProfile(streak: 3),
        now: now,
      );
      // Gaps: 3 days, 3 days. Avg = 3.
      expect(pattern.avgDaysBetweenDeposits, 3.0);
    });

    test('detects preferred goal', () {
      final deposits = [
        makeDeposit(id: 'd1', amount: 10000, createdAt: DateTime(2026, 7, 1), goalAAmount: 10000),
        makeDeposit(id: 'd2', amount: 10000, createdAt: DateTime(2026, 7, 3), goalAAmount: 10000),
        makeDeposit(id: 'd3', amount: 10000, createdAt: DateTime(2026, 7, 5), goalBAmount: 10000),
      ];
      final pattern = analyzer.analyze(
        deposits: deposits,
        profile: makeProfile(streak: 3),
        now: now,
      );
      expect(pattern.preferredGoalId, 'goal_a');
    });

    test('detects increasing deposits', () {
      final deposits = [
        makeDeposit(id: 'd1', amount: 5000, createdAt: DateTime(2026, 6, 1)),
        makeDeposit(id: 'd2', amount: 5000, createdAt: DateTime(2026, 6, 8)),
        makeDeposit(id: 'd3', amount: 15000, createdAt: DateTime(2026, 7, 1)),
        makeDeposit(id: 'd4', amount: 15000, createdAt: DateTime(2026, 7, 8)),
      ];
      final pattern = analyzer.analyze(
        deposits: deposits,
        profile: makeProfile(streak: 7),
        now: now,
      );
      expect(pattern.depositsIncreasing, isTrue);
    });

    test('detects non-increasing deposits', () {
      final deposits = [
        makeDeposit(id: 'd1', amount: 10000, createdAt: DateTime(2026, 6, 1)),
        makeDeposit(id: 'd2', amount: 10000, createdAt: DateTime(2026, 6, 8)),
        makeDeposit(id: 'd3', amount: 10000, createdAt: DateTime(2026, 7, 1)),
        makeDeposit(id: 'd4', amount: 10000, createdAt: DateTime(2026, 7, 8)),
      ];
      final pattern = analyzer.analyze(
        deposits: deposits,
        profile: makeProfile(streak: 7),
        now: now,
      );
      expect(pattern.depositsIncreasing, isFalse);
    });
  });

  group('PatternAnalyzerService — streak trend', () {
    test('streak 0 → inactive', () {
      final pattern = analyzer.analyze(
        deposits: [
          makeDeposit(id: 'd1', amount: 5000, createdAt: now.subtract(const Duration(days: 1))),
        ],
        profile: makeProfile(streak: 0),
        now: now,
      );
      expect(pattern.streakTrend, StreakTrend.inactive);
    });

    test('streak 3, last deposit 1 day ago → increasing', () {
      final pattern = analyzer.analyze(
        deposits: [
          makeDeposit(id: 'd1', amount: 5000, createdAt: now.subtract(const Duration(days: 1))),
        ],
        profile: makeProfile(streak: 3),
        now: now,
      );
      expect(pattern.streakTrend, StreakTrend.increasing);
    });

    test('streak 7, last deposit 1 day ago → stable', () {
      final pattern = analyzer.analyze(
        deposits: [
          makeDeposit(id: 'd1', amount: 5000, createdAt: now.subtract(const Duration(days: 1))),
        ],
        profile: makeProfile(streak: 7),
        now: now,
      );
      expect(pattern.streakTrend, StreakTrend.stable);
    });

    test('streak 5, last deposit 4 days ago → breaking', () {
      final pattern = analyzer.analyze(
        deposits: [
          makeDeposit(id: 'd1', amount: 5000, createdAt: now.subtract(const Duration(days: 4))),
        ],
        profile: makeProfile(streak: 5),
        now: now,
      );
      expect(pattern.streakTrend, StreakTrend.breaking);
    });

    test('streak 5, last deposit 10 days ago → inactive', () {
      final pattern = analyzer.analyze(
        deposits: [
          makeDeposit(id: 'd1', amount: 5000, createdAt: now.subtract(const Duration(days: 10))),
        ],
        profile: makeProfile(streak: 5),
        now: now,
      );
      expect(pattern.streakTrend, StreakTrend.inactive);
    });
  });

  group('PatternAnalyzerService — consistency score', () {
    test('high consistency (daily deposits, long streak)', () {
      final deposits = List.generate(10, (i) {
        return makeDeposit(
          id: 'd$i',
          amount: 5000,
          createdAt: now.subtract(Duration(days: 10 - i)),
        );
      });
      final pattern = analyzer.analyze(
        deposits: deposits,
        profile: makeProfile(streak: 30),
        now: now,
      );
      expect(pattern.consistencyScore, greaterThanOrEqualTo(70));
    });

    test('low consistency (sparse deposits, no streak)', () {
      final deposits = [
        makeDeposit(id: 'd1', amount: 5000, createdAt: now.subtract(const Duration(days: 60))),
        makeDeposit(id: 'd2', amount: 5000, createdAt: now.subtract(const Duration(days: 30))),
      ];
      final pattern = analyzer.analyze(
        deposits: deposits,
        profile: makeProfile(streak: 0),
        now: now,
      );
      expect(pattern.consistencyScore, lessThan(50));
    });
  });

  // ── CoachAdviceGenerator ──────────────────────────────────────────

  group('CoachAdviceGenerator — primary advice', () {
    test('no deposits → urgent "Перший крок"', () {
      final pattern = analyzer.analyze(
        deposits: const [],
        profile: makeProfile(),
        now: now,
      );
      final advice = coach.generate(pattern);
      expect(advice.priority, AdvicePriority.urgent);
      expect(advice.title, contains('Перший'));
      expect(advice.emoji, '🎯');
    });

    test('7+ days since last → urgent "Серія під загрозою"', () {
      final deposits = [
        makeDeposit(id: 'd1', amount: 5000, createdAt: now.subtract(const Duration(days: 10))),
      ];
      final pattern = analyzer.analyze(
        deposits: deposits,
        profile: makeProfile(streak: 5),
        now: now,
      );
      final advice = coach.generate(pattern);
      expect(advice.priority, AdvicePriority.urgent);
      expect(advice.title, contains('загрозою'));
    });

    test('3-6 days since last → warning "Не втрачайте темп"', () {
      final deposits = [
        makeDeposit(id: 'd1', amount: 5000, createdAt: now.subtract(const Duration(days: 4))),
      ];
      final pattern = analyzer.analyze(
        deposits: deposits,
        profile: makeProfile(streak: 5),
        now: now,
      );
      final advice = coach.generate(pattern);
      expect(advice.priority, AdvicePriority.warning);
      expect(advice.title, contains('темп'));
    });

    test('streak 30+ → success "Безсмертний вогонь"', () {
      final deposits = [
        makeDeposit(id: 'd1', amount: 5000, createdAt: now.subtract(const Duration(days: 1))),
      ];
      final pattern = analyzer.analyze(
        deposits: deposits,
        profile: makeProfile(streak: 30),
        now: now,
      );
      final advice = coach.generate(pattern);
      expect(advice.priority, AdvicePriority.success);
      expect(advice.title, contains('Безсмертний'));
    });

    test('deposits increasing → success "Зростаюча сила"', () {
      final deposits = [
        makeDeposit(id: 'd1', amount: 5000, createdAt: DateTime(2026, 6, 1)),
        makeDeposit(id: 'd2', amount: 5000, createdAt: DateTime(2026, 6, 8)),
        makeDeposit(id: 'd3', amount: 15000, createdAt: DateTime(2026, 7, 1)),
        makeDeposit(id: 'd4', amount: 15000, createdAt: now.subtract(const Duration(days: 1))),
      ];
      final pattern = analyzer.analyze(
        deposits: deposits,
        profile: makeProfile(streak: 5),
        now: now,
      );
      final advice = coach.generate(pattern);
      expect(advice.priority, AdvicePriority.success);
      expect(advice.title, contains('Зростаюча'));
    });

    test('new saver → info "Перші кроки"', () {
      final deposits = [
        makeDeposit(id: 'd1', amount: 5000, createdAt: now.subtract(const Duration(days: 1))),
      ];
      final pattern = analyzer.analyze(
        deposits: deposits,
        profile: makeProfile(streak: 1),
        now: now,
      );
      final advice = coach.generate(pattern);
      expect(advice.priority, AdvicePriority.info);
      expect(advice.title, contains('Перші'));
    });
  });

  group('CoachAdviceGenerator — generateTips', () {
    test('returns 1-3 tips', () {
      final deposits = [
        makeDeposit(id: 'd1', amount: 5000, createdAt: now.subtract(const Duration(days: 1))),
      ];
      final pattern = analyzer.analyze(
        deposits: deposits,
        profile: makeProfile(streak: 3),
        now: now,
      );
      final tips = coach.generateTips(pattern);
      expect(tips.length, greaterThanOrEqualTo(1));
      expect(tips.length, lessThanOrEqualTo(3));
    });

    test('each tip has title, body, priority, emoji', () {
      final pattern = analyzer.analyze(
        deposits: const [],
        profile: makeProfile(),
        now: now,
      );
      final tips = coach.generateTips(pattern);
      for (final tip in tips) {
        expect(tip.title, isNotEmpty);
        expect(tip.body, isNotEmpty);
        expect(tip.emoji, isNotEmpty);
      }
    });
  });

  group('AdvicePriority enum', () {
    test('has 4 values', () {
      expect(AdvicePriority.values.length, 4);
    });
  });

  group('StreakTrend enum', () {
    test('has 4 values', () {
      expect(StreakTrend.values.length, 4);
    });
  });
}
