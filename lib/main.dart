import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'core/navigation/app_router.dart';
import 'core/providers/providers.dart';
import 'core/providers/l10n.dart';
import 'core/security/security_providers.dart';
import 'core/security/stub_encryption_service.dart';
import 'core/security/stub_secure_storage_service.dart';
import 'core/security/stub_root_detection_service.dart';
import 'core/theme/app_theme.dart';
import 'core/services/notification_service.dart';
import 'core/services/sound_service.dart';
import 'core/services/milestone_service.dart';
import 'core/services/weekly_challenge_service.dart';
import 'core/services/goal_dependency_service.dart';
import 'data/database.dart';
import 'data/settings_service.dart';

/// Provides the current [ThemeMode] based on the persisted setting.
final themeModeProvider = StateNotifierProvider<ThemeModeNotifier, ThemeMode>((ref) {
  final settings = ref.watch(settingsServiceProvider);
  return ThemeModeNotifier(settings);
});

class ThemeModeNotifier extends StateNotifier<ThemeMode> {
  final SettingsService _settings;

  ThemeModeNotifier(this._settings)
      : super(_settings.themeMode == 'light'
            ? ThemeMode.light
            : _settings.themeMode == 'dark'
                ? ThemeMode.dark
                : ThemeMode.system);

  void setThemeMode(ThemeMode mode) {
    final value = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    _settings.themeMode = value;
    state = mode;
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ── Phase 5: Security initialization ──────────────────────────────
  // Order matters:
  //   1. Hive (non-sensitive settings only — API keys moved to secure storage)
  //   2. Security services (encryption key, root detection)
  //   3. Drift database (uses encryption key if available)
  //   4. App services (notifications, sounds, etc.)

  // Initialize local Hive Key-Value store
  await Hive.initFlutter();

  // Open the primary configuration box
  final settingsBox = await Hive.openBox(SettingsService.boxName);
  final settingsService = SettingsService(settingsBox);

  // Initialize security services. In production, replace stubs with:
  //   - SqlcipherEncryptionService()
  //   - FlutterSecureStorageService()
  //   - PlayIntegrityRootDetectionService() (Android)
  //   - JailbreakDetectionService() (iOS)
  //
  // Stubs are used here so the app compiles without the platform-specific
  // packages. Uncomment the production imports in pubspec.yaml and swap
  // the implementations when ready.
  final encryptionService = StubEncryptionService();
  final secureStorageService = StubSecureStorageService();
  final rootDetectionService = StubRootDetectionService();

  // Initialize Drift Database.
  // In production, pass encryptionService to the connect() function
  // so the database opens with SQLCipher encryption.
  final database = AppDatabase();

  // Open notification storage box
  await Hive.openBox('notifications_box');

  // Initialize services
  await NotificationService().init();
  await MilestoneService.init();
  await WeeklyChallengeService.init();
  await GoalDependencyService.init();
  SoundService().isSoundEnabled = settingsService.isSoundEnabled;

  runApp(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(database),
        settingsServiceProvider.overrideWithValue(settingsService),
        // Phase 5: security service overrides
        encryptionServiceProvider.overrideWithValue(encryptionService),
        secureStorageServiceProvider.overrideWithValue(secureStorageService),
        rootDetectionServiceProvider.overrideWithValue(rootDetectionService),
      ],
      child: const PiggyVaultApp(),
    ),
  );
}

class PiggyVaultApp extends ConsumerWidget {
  const PiggyVaultApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final themeMode = ref.watch(themeModeProvider);
    final localeStr = ref.watch(localeProvider);
    final locale = localeStr == 'en'
        ? const Locale('en', 'US')
        : const Locale('uk', 'UA');

    return MaterialApp.router(
      title: 'PiggyVault',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      routerConfig: router,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('uk', 'UA'),
        Locale('en', 'US'),
      ],
      locale: locale,
    );
  }
}
