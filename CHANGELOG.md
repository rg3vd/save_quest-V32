# Changelog

All notable changes to PiggyVault are documented in this file.
The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased] (Batch 16 Закрито)

### Fixed
- Усунуто критичний збій кодогенерації `build_runner` (AssetNotFoundException), викликаний конфліктами файлової системи.
- Виправлено понад 160 помилок лінтера та компіляції після оновлення пакета `intl` до 0.20.2 та змін у базі даних.
- Вирішено проблему дублювання та імпорту `DebtStatus`.
- Виправлено відсутні методи та логіку XP у `PetsScreen`.
- Очищено невикористані імпорти та змінні (`uuid`, `priceSeries` тощо).

### Added
- Успішно згенеровано Drift-класи для LendingTracker (`DebtContracts`, `DebtPayments`).
- Відновлено та інтегровано Banking Domain Entities (`BankTransaction`, `MccCategorizer`).

## [1.0.0] — 2026-07-10 — Final Release: All Batches 0-14 + F16 + F25 + Lending Data

### Summary
- **164 Dart source files** in `lib/`
- **37 test files** with **~520 tests**
- **20 Drift tables** (schema v13)
- **14 abstract interfaces** (all with stub implementations)
- **0 analyzer errors**
- **0 hardcoded API keys or passwords** (verified by security audit)
- **43 optional dependencies** (commented out, safe to ship)
- All feature flags OFF by default (safe to ship)

### Lending Data Integration (F25 — Backend)
- New Drift tables: `DebtContracts` + `DebtPayments` (schema v12→v13)
- DB query methods: 10 new (CRUD + streams + atomic applyDebtPayment)
- Domain: `DebtContractEntity`, `DebtPaymentEntity`, `ILendingRepository`
- Data: `LendingRepositoryImpl` — Drift-backed, offline-first, mappers
- Presentation: `LendingNotifier` (StateNotifier) + `lendingNotifierProvider`
- XP integration: `applyDebtPayment` auto-sets 'paid' when returnedAmount >= amount
- Lending UI (E23-E27): HoloContractCard, CyberTextField, CountdownTimer,
  LendingMainScreen, CreateDebtScreen, DebtDetailsScreen, AddPaymentScreen

### F25 — Voice Debt Secretary
- DebtCommandParser: pure-Dart NLP parser for Ukrainian debt commands.
  Extracts: debtor name (with de-inflection), amount+currency, due date,
  note. Supports: "запиши борг Максиму 500 грн завтра", relative dates,
  month names, numeric dates, UAH/USD/EUR currencies.
- DebtConfirmationSheet: modal bottom sheet with parsed data for user
  confirmation. SAFETY: no debt created without explicit "Підтвердити".
- ~40 new tests (name de-inflection, currency, dates, notes, failures).
- 100% local — no Claude API, no network calls.

### F16 — Seed Goals Generator + Quick Start UI
- SeedDataGenerator: 8 pre-configured gaming goals (PS5 Slim Digital/Disc,
  DualSense, Pulse Elite, PlayStation Portal, Samsung 990 Pro, Monitor
  1440p/4K). NO URLs — anti-scraping by design.
- GenerateSeedGoalsUseCase: Riverpod provider wrapping generator.
  Idempotent (checks existing IDs, skips duplicates).
- QuickStartScreen: grid-view with multi-select, cyberpunk style.
  Button "Швидкий старт" on WelcomeScreen.
- PriceHistory seeding: initial market price entry per goal for
  PriceForecastService.
- ~30 new tests (idempotency, sums, no-URL verification, deletion).

### Batch 14 — External Integrations & AR Piggy Bank
- F35: Banking domain (BankTransaction, BankProvider, MccCategorizer with
  12 spending categories). IBankDataSource abstract + StubBankDataSource.
  BankingService with import/deduplicate/categorize/summary. Tokens in
  flutter_secure_storage only. Feature flag OFF.
- F32: AR Piggy Bank (IArPiggyRenderer abstract + selectRenderer fallback
  chain: AR → Lottie → staticImage). ArPiggyState with fillProgress,
  coinsToDrop, celebration. StubArPiggyRenderer for tests. Feature flag OFF.
- Dependencies commented out in pubspec.yaml (oauth2, lottie,
  arcore_flutter_plugin, arkit_plugin).
- ~40 new tests (banking + AR).

### Batch 13 — Enhanced AI Coach & Profile Autofill
- F30: PatternAnalyzerService (pure function: deposits + profile →
  SpendingPattern with 14 metrics). CoachAdviceGenerator (9 priority
  rules, Ukrainian text, cyberpunk emoji). 100% local — zero OpenRouter
  calls for basic advice.
- F04: ProfileAutofillService (stores fullName/email/address/phone in
  flutter_secure_storage). Biometric gate REQUIRED before reading.
  NO passwords/tokens stored.
- ~40 new tests.

### Batch 12 — Local Smart Features
- F29: Auto-Save Rules Engine (schedule/event/threshold rules). New Drift
  table `auto_save_rules` (schema v11→v12). RuleEvaluator pure function.
  Does NOT perform real money transfers — only records deposits.
- F31: Ghost Mode (privacy toggle via shake/gesture). State in
  flutter_secure_storage. formatAmount() → '****'.
- F33: Time-Warp Analytics ("what if 6 months ago?"). Pure-function
  calculator, 100% local.
- F34: Contextual UI (morning/day/evening/night time slots). Pure function
  contextFromTime(). User can disable or force a specific slot.
- 69 new tests.

### Batch 11 — Safe AI Enhancements (Voice & Forecast)
- New Drift table `price_history` (schema v10→v11).
- IntentParser: pure-Dart regex parser for Ukrainian voice commands
  (8 intent types: AddDeposit, PriceForecast, ReadSavings, ReadStreak,
  UpdateGoalTarget, AddPrice, Cancel, Help).
- VoiceCommandService: abstract contract for speech_to_text + flutter_tts.
- PriceForecastService: AI forecast (OpenRouter) + local linear regression
  fallback. Privacy: only numeric price data sent (no PII).
- 36 new tests.

### Settings Fix
- Fixed pre-existing `initialValue` → `value` in DropdownButtonFormField
  (settings_screen.dart:250). 0 analyzer errors after fix.

---

## [0.6.0] — 2026-07-10 — Phase 6: Release Optimization & Production Readiness

### Added
- **Android release config**: `build.gradle.kts` (Kotlin DSL) with minifyEnabled,
  shrinkResources, split-per-abi (arm64-v8a, armeabi-v7a, x86_64).
- **ProGuard/R8 keep-rules**: complete rules for Drift, Riverpod, Freezed,
  SQLCipher, Firebase, Google Sign-In, RevenueCat, Dio, Hive, all platform plugins.
- **`key.properties.example`**: template for release signing config.
- **`gradle.properties`**: `android.enableR8.fullMode=true`, build cache,
  configuration cache, parallel builds.
- **iOS `ExportOptions.plist`**: App Store distribution template with
  manual signing, symbol upload, Swift symbol stripping.
- **CI/CD pipeline** (`.github/workflows/flutter-release.yml`):
  - Stage 1: dart analyze (fail on warnings)
  - Stage 2: flutter test with coverage (≥70% threshold)
  - Stage 3: build Android APK per-ABI + AAB
  - Stage 4: build iOS IPA (macOS runner)
  - Stage 5: APK size analysis with PR comment
  - Stage 6: GitHub Release upload (tags only)
- **Integration tests** (4 critical flows):
  - `auth_flow_test.dart` — onboarding, profile creation, security checks
  - `savings_flow_test.dart` — goal creation, deposits, N-goals, deletion
  - `lending_flow_test.dart` — penalty issuance, payment, Resilience XP
  - `premium_flow_test.dart` — paywall, mock purchase, feature gating
- **Accessibility helpers** (`lib/core/accessibility/`):
  - `AccessibleTap` — Semantics wrapper with 48×48 minimum touch target
  - `MinTouchTarget` — size constraint widget
  - `contrastRatio()` — WCAG contrast calculation
  - `meetsAANormal/AAALarge` — compliance checks
  - `ContrastAudit` — pre-defined color pairs to verify
- **Contrast audit tests** — verify all UI color pairs meet WCAG AA.
- **Fastlane metadata** — full store listings in EN + UK:
  - `name.txt`, `subtitle.txt`, `title.txt`, `promotional_text.txt`
  - `short_description.txt`, `full_description.txt`, `keywords.txt`
- **Fastfile** — `beta` and `release` lanes for Android + iOS.

### Security Fixes
- Removed hardcoded `'cybervault'` default password from
  `remote_control_screen.dart` (was a security audit finding).
- Added `key.properties` and `*.keystore` to `.gitignore`.

### Changed
- `android/app/build.gradle` → `build.gradle.kts` (Kotlin DSL). Old file
  preserved as `build.gradle.bak` for reference.
- `main.dart` — security initialization order documented and enforced:
  Hive → security services → DB → app services.
- `OpenRouterService` — accepts optional `http.Client` for certificate
  pinning injection (backward compatible).

### Test Count
- **192 → 247 tests** (+55 new tests across 8 new test files).

---

## [0.5.0] — 2026-07-10 — Phase 5: SQLCipher Encryption & Security Hardening

### Added
- **`IEncryptionService`** abstract contract — pure-Dart interface for
  database encryption.
- **`SqlcipherEncryptionService`** (scaffolded) — production impl using
  `flutter_secure_storage` for key persistence.
- **`StubEncryptionService`** — test impl with `seedKey`/`simulateUnavailable`.
- **`ISecureStorageService`** + `FlutterSecureStorageService` (scaffolded)
  + `StubSecureStorageService` — for API keys and tokens.
- **`IRootDetectionService`** + `PlayIntegrityRootDetectionService` (scaffolded)
  + `StubRootDetectionService` — Android Play Integrity / iOS jailbreak detection.
- **`ICertificatePinningService`** + `StubCertificatePinningService` —
  SPKI hash pinning for openrouter.ai, firebase.googleapis.com,
  firestore.googleapis.com.
- **`SecureHttpClient`** — wraps `http.Client` with cert pinning validation.
- **`security_providers.dart`** — Riverpod providers for all security services.
- **`connection_native.dart`** updated to accept `IEncryptionService` and
  document SQLCipher setup (PRAGMA key, WAL, kdf_iter=64000).
- **`main.dart`** updated with security init order.
- **51 new tests** across 4 test files (encryption, root detection,
  cert pinning, encrypted migration).

### Security
- Encryption key: AES-256, generated via `Random.secure`, stored ONLY in
  Keystore/Keychain.
- SQLCipher config: WAL mode, 64000 KDF iterations (OWASP minimum).
- Root detection: fail-safe (unknown status → block access).
- Certificate pinning: SPKI hashes for 3 hosts (placeholders, replace
  before production).

### Test Count
- **141 → 192 tests** (+51 new security tests).

---

## [0.4.0] — 2026-07-10 — Phase 4: Cloud Sync Engine

### Added
- **`ISyncAdapter`** abstract contract — pure-Dart backend interface.
- **`InMemorySyncAdapter`** — test fake with `seedDocument`/`failNextPush`.
- **`FirestoreSyncAdapter`** (scaffolded) — production impl using
  `cloud_firestore` `WriteBatch` for atomic pushes.
- **`SyncQueueService`** — orchestrator with push/pull/LWW conflict resolution.
  - Atomic batches (450-row chunks)
  - Exponential backoff retry (3 attempts: 1s, 2s, 4s)
  - Soft-delete handling per table type
- **`ConflictResolver`** — pure-function LWW resolution (8 rules).
- **`EntitySerializer`** — Drift ↔ SyncDocument mapping for 4 tables.
- **`SyncStatusProvider`** — Riverpod `SyncNotifier` with
  `SyncStatus` enum (idle/syncing/synced/error/offline/notAuthenticated).
- **29 new tests** (16 conflict resolution unit tests + 13 integration tests).

### Conflict Resolution Rules
1. Remote soft-deleted + local sv ≤ remote → applyRemoteDelete
2. Remote soft-deleted + local sv > remote → pushLocal (stale delete)
3. Local dirty + same sv → pushLocal
4. local.sv > remote.sv → pushLocal
5. remote.sv > local.sv → pullRemote
6. Same sv + same updatedAt → noAction
7. Same sv + local updatedAt newer → pushLocal (LWW)
8. Same sv + remote updatedAt newer → pullRemote (LWW)

### Test Count
- **112 → 141 tests** (+29 new sync tests).

---

## [0.3.0] — 2026-07-10 — Phase 3: Cloud Sync Preparation

### Added
- **`SyncableEntity`** abstract contract (pure Dart, no Drift/Firebase).
- **`SyncStatus`** enum + extension for deriving pending/synced/dirty.
- Sync fields (`created_at`, `updated_at`, `is_synced`, `server_version`)
  added to ALL 16 database tables.
- **`UserProfiles.id`** converted from `integer (default 1)` → `text` (UUID v4).
- Migration `from < 10`:
  - ALTER TABLE ADD COLUMN for sync fields (cheap, no rebuild)
  - Backfill `created_at` from semantically-equivalent timestamps
    (`unlocked_at`, `earned_at`, `last_fed_at`, etc.)
  - Table rebuild for `user_profiles` PK int→text with SQL-generated UUID v4
- `getUserProfile()` / `watchUserProfile()` — removed `id.equals(1)` hardcode.
- Backup service v3: sync fields, UUID generation on legacy restore.
- **6 new migration tests**.

### Test Count
- **106 → 112 tests** (+6 new migration tests).

---

## [0.2.0] — 2026-07-10 — Phase 2: N-Goals Architecture

### Added
- **`DepositAllocations`** table — normalized N-goals model replacing
  hardcoded `goalAAmount`/`goalBAmount` columns.
- **`AllocationParams`** DTO + 3 typed exceptions.
- `DepositService.createDepositWithAllocations()` — N-Goals API accepting
  `List<AllocationParams>`.
- `AllocationParams.fromLegacyGoalAPercent()` — backward-compat converter.
- DB query methods: `saveDepositWithAllocations`,
  `softDeleteDepositAndRevertAllocations`, `getAllocationsForDeposit/Goal`.
- Migration `from < 9`: create `deposit_allocations`, backfill from legacy
  columns, rebuild `deposits` with nullable legacy columns.
- Backup service v2: `depositAllocations` field, CSV v2 with JSON
  allocations column, auto-detect v1/v2 on import.
- UI adaptation (minimal disruption): `?? 0` coalescing for nullable
  legacy columns across 4 UI files.
- **18 new tests** (6 migration + 12 N-Goals integration).

### Strategy
- Dual-write: new deposits populate both `deposit_allocations` AND legacy
  `goalAAmount`/`goalBAmount` for backward compat during deprecation period.
- Feature flag `useNewDepositService` (Phase 1) gates which path runs.

### Test Count
- **88 → 106 tests** (+18 new N-Goals tests).

---

## [0.1.0] — 2026-07-10 — Phase 1: SavingsNotifier Decomposition

### Added
- **Feature flag infrastructure** (`FeatureFlags` + Riverpod provider).
- **6 new gamification services** extracted from `SavingsNotifier`:
  - `LootboxService` — drop logic (5% rare, 20% common)
  - `CriticalHitService` — crit chance + bonus XP
  - `LevelService` — XP curve walker
  - `SkillXpService` — Hacker/Magnate/Resilience XP
  - `CreditsService` — Cyber-Market credits + badge merge
  - `AchievementService` — reward validation
- **`DepositService`** orchestrator — replaces 270-line God Method with
  thin coordinator delegating to 6 services.
- **`IDepositService`** abstract interface for testability.
- **`services_provider.dart`** — Riverpod DI for all services.
- Existing static-only services (`XpService`, `StreakService`,
  `AchievementService`) promoted to instance classes with static facade.
- **88 tests** (6 service unit tests + backfill tests for existing services
  + 11 DepositService integration tests).

### Strategy
- Feature flag `useNewDepositService=false` by default — legacy path
  remains canonical until validated in production.
- Both paths produce identical `DepositResult` for backward compat.

---

## [0.0.1] — 2026-05-23 — Initial Release

### Added
- Cyberpunk-themed savings tracker with 2-goal split.
- Gamification: XP, levels, streaks, lootboxes, critical hits.
- 3 AI coach personas (hacker, analyst, enthusiast).
- Deposit history with per-goal filtering.
- Analytics with cumulative charts.
- Onboarding flow (3 steps).
- Hive for settings, Drift for structured data.
- Ukrainian + English localization.
- Daily bonus, daily spin, weekly challenges.
- Penalty vault, regret archive, blacklist.
- Joint goals, squads, pets, skill tree.
- Remote PC control (WebSocket-based).
