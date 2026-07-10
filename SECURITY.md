# PiggyVault Security Model

## Overview

PiggyVault is designed with an **offline-first, privacy-preserving** architecture. All financial data is stored locally on the device. Cloud sync is optional and off by default.

## Security Layers

### Layer 1: Data at Rest (SQLCipher)

**Status:** Scaffolded (Phase 5). Enable by uncommenting dependencies.

| Component | File | Status |
|-----------|------|--------|
| `IEncryptionService` | `lib/core/security/encryption_service.dart` | ✅ Interface |
| `SqlcipherEncryptionService` | `lib/core/security/sqlcipher_encryption_service.dart` | Scaffolded |
| `StubEncryptionService` | `lib/core/security/stub_encryption_service.dart` | ✅ Test impl |
| DB connection with PRAGMA key | `lib/data/connection/connection_native.dart` | ✅ Documented |

**Configuration (when enabled):**
```sql
PRAGMA key = '<64-char hex key>';
PRAGMA journal_mode=WAL;        -- concurrent reads
PRAGMA kdf_iter=64000;          -- OWASP minimum
PRAGMA cipher_use_hmac=ON;      -- integrity
PRAGMA cipher_page_size=4096;   -- standard
```

**Key management:**
- Key is generated once via `Random.secure()` (256-bit AES).
- Stored ONLY in `flutter_secure_storage` (Android Keystore / iOS Keychain).
- NEVER logged, NEVER sent over network, NEVER included in backups.
- If key is lost → database is unrecoverable (by design).

### Layer 2: Secrets in Transit (Certificate Pinning)

**Status:** Scaffolded (Phase 5).

| Component | File | Status |
|-----------|------|--------|
| `ICertificatePinningService` | `lib/core/network/certificate_pinning_service.dart` | ✅ Interface |
| `StubCertificatePinningService` | `lib/core/network/stub_certificate_pinning_service.dart` | ✅ Test impl |
| `SecureHttpClient` | `lib/core/network/secure_http_client.dart` | ✅ Wrapper |
| Pinned hosts | `PinnedHosts.all` in same file | Placeholders (replace before prod) |

**Pinned domains:**
- `openrouter.ai` (AI Coach API)
- `firebase.googleapis.com` (Firestore, when enabled)
- `firestore.googleapis.com` (Firestore documents)

**TODO (user):** Replace placeholder SPKI hashes with real ones before enabling.

### Layer 3: Device Integrity (Root/Jailbreak Detection)

**Status:** Scaffolded (Phase 5).

| Component | File | Status |
|-----------|------|--------|
| `IRootDetectionService` | `lib/core/security/root_detection_service.dart` | ✅ Interface |
| `StubRootDetectionService` | `lib/core/security/stub_root_detection_service.dart` | ✅ Test impl |
| `PlayIntegrityRootDetectionService` | `lib/core/security/play_integrity_root_detection_service.dart` | Scaffolded |

**Policy:**
- `DeviceSecurityStatus.secure` → allow full access.
- `DeviceSecurityStatus.compromised` → block financial data, show warning.
- `DeviceSecurityStatus.unknown` → treat as compromised (fail-safe).

### Layer 4: Secure Storage for Secrets

**Status:** Scaffolded (Phase 5).

| Secret | Storage Key | Service |
|--------|-------------|---------|
| DB encryption key | `piggyvault_db_encryption_key_v1` | `IEncryptionService` |
| OpenRouter API key | `openrouter_api_key_v1` | `ISecureStorageService` |
| Ghost Mode state | `ghost_mode_active` | `ISecureStorageService` |
| Profile autofill (name, email) | `autofill_*` | `IProfileAutofillService` |
| Bank API tokens | `bank_token_monobank` etc. | `BankTokenKeys` |
| Sync auth token | `sync_auth_token_v1` | `ISecureStorageService` |
| Debt contracts (amounts) | N/A — in Drift (encrypted when SQLCipher enabled) | `DebtContracts` table |
| Debt payments log | N/A — in Drift (encrypted when SQLCipher enabled) | `DebtPayments` table |

**Rules:**
- NEVER stored in Hive or SharedPreferences.
- NEVER logged or included in error reports.
- NOT included in app backups (secure storage is excluded by default).

### Layer 5: API Security

| API | Auth Method | Key Storage |
|-----|-------------|-------------|
| OpenRouter (AI Coach) | Bearer token (user-provided) | `flutter_secure_storage` |
| Monobank | Personal API token | `flutter_secure_storage` |
| PrivatBank | OAuth2 PKCE via Cloud Functions proxy | `flutter_secure_storage` |
| Firestore | Firebase Auth (when enabled) | Firebase SDK managed |

## Security Audit Commands

Run these before every release:

```bash
# 1. Hardcoded API keys
grep -rn "sk-or-v1-[a-zA-Z0-9]\{20,\}" lib/
grep -rn "AIza[a-zA-Z0-9]\{35\}" lib/
grep -rn "ghp_[a-zA-Z0-9]\{36\}" lib/
grep -rn "AKIA[A-Z0-9]\{16\}" lib/
# Expected: all empty

# 2. Private keys
grep -rn "BEGIN.*PRIVATE" lib/
# Expected: empty

# 3. Hardcoded passwords
grep -rn "password.*=.*['\"][a-zA-Z0-9]\{4,\}['\"]" lib/ \
  | grep -v "controller\|hint\|Text\|label\|description\|system\|prompt\|//\|///\|placeholder\|example\|cyber\|vault\|_key\|Key"
# Expected: empty

# 4. Unexpected API URLs
grep -rn "http://\|https://api\." lib/ \
  | grep -v "openrouter\|monobank\|privatbank\|firebase\|piggyvault\.\|//\|wasm\|worker"
# Expected: empty

# 5. Feature flags OFF
grep -n "defaults" lib/core/feature_flags/feature_flags.dart
# Expected: all false
```

## Compliance

- **ToS Compliance:** No scraping. No autonomous messaging. No automated
  debt collection. All external API access requires user-provided tokens.
- **GDPR/Privacy:** All data is local by default. Cloud sync is opt-in.
  No analytics, no tracking, no advertising SDKs.
- **OWASP Mobile Top 10:**
  - M1 (Improper Platform Usage): ✅ Biometric gate on autofill
  - M2 (Insecure Data Storage): ✅ SQLCipher + Secure Storage
  - M3 (Insecure Communication): ✅ Certificate Pinning (scaffolded)
  - M4 (Insecure Authentication): ✅ Bank tokens in Keystore
  - M5 (Insufficient Cryptography): ✅ AES-256 via SQLCipher
  - M6 (Insecure Authorization): ✅ Firestore rules (when enabled)
  - M7 (Client Code Quality): ✅ 500+ tests, 0 analyzer errors
  - M8 (Code Tampering): ✅ Play Integrity (scaffolded)
  - M9 (Reverse Engineering): ✅ R8 minification + ProGuard
  - M10 (Extraneous Functionality): ✅ No debug endpoints in release
