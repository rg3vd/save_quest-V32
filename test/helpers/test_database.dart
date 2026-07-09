/// In-memory Drift database helper for tests.
///
/// Creates an [AppDatabase] backed by `NativeDatabase.memory()` so each
/// test gets a fresh, fast, file-less database. The same helper is used
/// by both unit tests (for services that touch the DB) and integration
/// tests (for DepositService).
library;

import 'package:drift/native.dart';
import 'package:piggyvault/data/database.dart';

/// Build a fresh in-memory [AppDatabase]. Caller is responsible for
/// `db.close()` in `tearDown` — or pass `autoClose: true` and we wrap
/// it in a disposable.
AppDatabase buildTestDatabase() {
  return AppDatabase.connect(NativeDatabase.memory(
    logStatements: false,
  ));
}

/// Seed the database with the two canonical goals used by the legacy
/// schema (`goal_a`, `goal_b`). Tests that exercise deposit flow should
/// call this once before running assertions.
Future<void> seedCanonicalGoals(
  AppDatabase db, {
  int targetAmountCents = 2500000, // 25 000 UAH
}) async {
  final now = DateTime(2026, 1, 1);
  await db.insertGoal(Goal(
    id: 'goal_a',
    name: 'PlayStation 5',
    targetAmount: targetAmountCents,
    currentAmount: 0,
    currency: '₴',
    accentColor: '#6366F1',
    createdAt: now,
    updatedAt: now,
    isSynced: false,
    serverVersion: 0,
  ));
  await db.insertGoal(Goal(
    id: 'goal_b',
    name: 'Ігровий Монітор',
    targetAmount: 1500000,
    currentAmount: 0,
    currency: '₴',
    accentColor: '#10B981',
    createdAt: now,
    updatedAt: now,
    isSynced: false,
    serverVersion: 0,
  ));
}

/// Insert a minimal user profile with a fixed test UUID.
/// Phase 3: id is now text (UUID), not integer 1.
Future<void> seedUserProfile(AppDatabase db) async {
  final now = DateTime(2026, 1, 1);
  await db.insertUserProfile(UserProfile(
    id: 'test-user-profile-uuid',
    xp: 0,
    level: 1,
    streakCount: 0,
    maxStreak: 0,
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
    createdAt: now,
    updatedAt: now,
    isSynced: false,
    serverVersion: 0,
  ));
}
