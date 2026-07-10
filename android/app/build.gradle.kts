// Phase 6 — Release-ready Android build configuration (Kotlin DSL).
//
// Replaces the legacy `build.gradle` (Groovy). The Groovy file is
// preserved as `build.gradle.bak` for reference; delete it once this
// Kotlin DSL version is verified working.
//
// Key release optimizations enabled:
//   - minifyEnabled + shrinkResources: ~60% APK size reduction
//   - split-per-abi: per-architecture APKs (arm64-v8a, armeabi-v7a, x86_64)
//     instead of a fat APK — users download only their device's ABI
//   - R8 fullMode (in gradle.properties): aggressive tree-shaking
//   - Signing config from key.properties (never commit the actual key)
//
// IMPORTANT: Before first release build:
//   1. Copy key.properties.example → key.properties
//   2. Fill in the real keystore path + passwords
//   3. NEVER commit key.properties (it's in .gitignore)
//   4. Run: flutter build apk --release --split-per-abi

import java.util.Properties
import java.io.FileInputStream

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// ── Signing config (loaded from key.properties, never committed) ──
// Falls back to debug signing if key.properties is missing (e.g. CI
// running unit tests without a release keystore).
val keystoreProperties = Properties().apply {
    val keystoreFile = rootProject.file("key.properties")
    if (keystoreFile.exists()) {
        load(FileInputStream(keystoreFile))
    }
}

android {
    namespace = "com.piggyvault.piggyvault"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_1_8
        targetCompatibility = JavaVersion.VERSION_1_8
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_1_8
    }

    defaultConfig {
        applicationId = "com.piggyvault.piggyvault"
        // minSdk 24 required by Play Integrity API (Phase 5).
        // If you disable Play Integrity, you can lower to 21.
        minSdk = 24
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName

        // MultiDex enabled for large method count (Drift + Firebase + sync).
        multiDexEnabled = true

        // ABI splits — produces 3 APKs instead of 1 fat APK.
        // Users download only their device's architecture (~7MB each
        // instead of ~21MB fat). Play Store serves the right one.
        ndk {
            abiFilters += listOf("armeabi-v7a", "arm64-v8a", "x86_64")
        }
    }

    signingConfigs {
        create("release") {
            if (keystoreProperties.containsKey("storeFile")) {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = file(keystoreProperties["storeFile"] as String)
                storePassword = keystoreProperties["storePassword"] as String
            }
        }
    }

    buildTypes {
        release {
            // Sign with the release key if available; fall back to
            // debug for `flutter run --release` during development.
            signingConfig = if (keystoreProperties.containsKey("storeFile")) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }

            // ── R8 / ProGuard ──────────────────────────────────────
            // minifyEnabled: removes unused code (tree-shaking)
            // shrinkResources: removes unused resources (drawables, strings)
            // proguardFiles: keep-rules for Drift, Riverpod, Freezed, etc.
            //
            // Without these keep-rules, R8 will delete generated code
            // (Drift's database.g.dart, Riverpod's .g.dart, Freezed
            // classes) and the app will crash on launch with
            // ClassNotFoundException.
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
        }

        debug {
            // No minification in debug — faster builds, better stack traces.
            isMinifyEnabled = false
            isShrinkResources = false
            signingConfig = signingConfigs.getByName("debug")
        }
    }

    // Per-ABI APK splits. Combined with `flutter build apk --split-per-abi`,
    // produces 3 APKs. Each is ~7MB vs ~21MB fat APK.
    splits {
        abi {
            isEnable = true
            reset()
            include("armeabi-v7a", "arm64-v8a", "x86_64")
            isUniversalApk = false  // Don't produce the fat APK.
        }
    }

    // Tree-shake unused icon fonts (MaterialIcons has ~1200 icons;
    // typical app uses ~50). Saves ~100KB.
    // This is a Flutter-level flag, set in gradle.properties:
    //   extra-front-end-options=--tree-shake-icons
    // (Already enabled by default in Flutter 3.x+)

    buildFeatures {
        buildConfig = true  // Required by some plugins (e.g. firebase)
    }
}

flutter {
    source = "../.."
}

dependencies {
    // MultiDex for large method count.
    implementation("androidx.multidex:multidex:2.0.1")
}
