# Phase 6 — ProGuard / R8 keep-rules for PiggyVault.
#
# This file is referenced by android/app/build.gradle.kts and is
# critical for release builds. Without these keep-rules, R8 fullMode
# will delete generated code (Drift, Riverpod, Freezed) and the app
# will crash on launch with ClassNotFoundException.
#
# Rule categories:
#   1. Flutter engine + Dart VM
#   2. Drift (database codegen)
#   3. Riverpod (provider codegen)
#   4. Freezed (data classes)
#   5. SQLCipher (native crypto)
#   6. Firebase (Auth + Firestore)
#   7. Google Sign-In
#   8. RevenueCat (purchases_flutter)
#   9. HTTP / Dio (networking)
#  10. Hive (key-value storage)
#  11. UUID / crypto (utility)
#  12. Platform plugins (path_provider, etc.)

# ─────────────────────────────────────────────────────────────────────
# 1. Flutter engine + Dart VM
# ─────────────────────────────────────────────────────────────────────
# The Flutter engine uses JNI to call into Dart code. R8 must not
# remove any Flutter-generated classes or native method bindings.
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-dontwarn io.flutter.embedding.**

# Flutter's PlumberService and JNIAccess use reflection.
-keep class io.flutter.view.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.embedding.engine.** { *; }

# ─────────────────────────────────────────────────────────────────────
# 2. Drift (database codegen)
# ─────────────────────────────────────────────────────────────────────
# Drift generates database.g.dart with classes like $AppDatabase,
# GoalsCompanion, etc. These are accessed via reflection by the
# Drift runtime. Keep ALL generated classes.
-keep class * extends com.squareup.sqldelight.TransacterImpl { *; }
-keep class * implements drift.runtime.QueryRuntime { *; }
-keep @drift.internal.QueryRuntime class * { *; }

# Keep all Drift-generated companions and data classes.
-keep class **Companion { *; }
-keep class **$*Table { *; }
-keep class **$$Schema { *; }
-keep class **$Database { *; }

# Drift uses TypeConverters registered via reflection.
-keep @drift.TypeConverter class * { *; }
-keep class * implements drift.TypeConverter { *; }

# Drift's NativeDatabase uses JNI to call sqlite3.
-keep class io.flutter.plugins.sqlite3.** { *; }

# ─────────────────────────────────────────────────────────────────────
# 3. Riverpod (provider codegen)
# ─────────────────────────────────────────────────────────────────────
# Riverpod's .g.dart files use reflection to instantiate providers.
# Keep all generated provider classes and their notifiers.
-keep class * extends riverpod.ProviderBase { *; }
-keep class * extends riverpod.StateNotifierProvider { *; }
-keep class * extends riverpod.StateProvider { *; }
-keep class * extends riverpod.FutureProvider { *; }
-keep class * extends riverpod.StreamProvider { *; }

# Keep all classes annotated with @riverpod.
-keep @riverpod.Riverpod class * { *; }
-keep class *$Provider { *; }
-keep class *$Notifier { *; }

# Riverpod's internals.
-keep class riverpod.** { *; }
-keep class hooks_riverpod.** { *; }
-keep class flutter_riverpod.** { *; }

# ─────────────────────────────────────────────────────────────────────
# 4. Freezed (data classes)
# ─────────────────────────────────────────────────────────────────────
# Freezed generates copyWith, ==, hashCode, toJson. These use
# reflection for serialization. Keep all Freezed classes and their
# generated extensions.
-keep @freezed.Freezed class * { *; }
-keep class *$* extends *Freezed { *; }
-keep class **Freezed { *; }

# JsonSerializable (used by Freezed .fromJson).
-keep class **JsonKeys { *; }
-keep @json_serializable.JsonSerializable class * { *; }

# ─────────────────────────────────────────────────────────────────────
# 5. SQLCipher (native crypto)
# ─────────────────────────────────────────────────────────────────────
# SQLCipher's native library is loaded via JNI. Keep the loader class
# and all native method declarations.
-keep class net.zetetic.database.** { *; }
-keep class net.zetetic.database.sqlcipher.** { *; }
-keepclasseswithmembernames class * {
    native <methods>;
}

# sqlcipher_flutter_libs uses method channels.
-keep class io.flutter.plugins.sqlcipher_flutter_libs.** { *; }

# ─────────────────────────────────────────────────────────────────────
# 6. Firebase (Auth + Firestore)
# ─────────────────────────────────────────────────────────────────────
# Firebase uses reflection extensively for serialization and
# deserialization of Firestore documents.
-keep class com.google.firebase.** { *; }
-keep class io.flutter.plugins.firebase.** { *; }
-keep class com.google.firebase.auth.** { *; }
-keep class com.google.firebase.firestore.** { *; }

# Firestore's DocumentSnapshot and QuerySnapshot are deserialized
# via reflection — keep all model classes annotated with @FirestoreSerializable.
-keep @com.google.firebase.firestore.FirebaseFirestoreSerializable class * { *; }

# Cloud Firestore uses ProtoBuffer-like serialization.
-keep class com.google.protobuf.** { *; }
-dontwarn com.google.protobuf.**

# Firebase Installations (used by Analytics + Crashlytics).
-keep class com.google.firebase.installations.** { *; }

# ─────────────────────────────────────────────────────────────────────
# 7. Google Sign-In
# ─────────────────────────────────────────────────────────────────────
-keep class com.google.android.gms.auth.** { *; }
-keep class com.google.android.gms.common.** { *; }
-keep class io.flutter.plugins.googlesignin.** { *; }

# GoogleSignInAccount is serialized via reflection.
-keep class com.google.android.gms.auth.api.signin.GoogleSignInAccount { *; }
-keep class com.google.android.gms.auth.api.signin.GoogleSignInOptions { *; }

# ─────────────────────────────────────────────────────────────────────
# 8. RevenueCat (purchases_flutter)
# ─────────────────────────────────────────────────────────────────────
# RevenueCat uses reflection to deserialize entitlements and offerings.
-keep class com.revenuecat.purchases.** { *; }
-keep class com.revenuecat.purchases_common.** { *; }
-keep class io.flutter.plugins.inapppurchase.** { *; }

# PurchasesPackage and StoreTransaction are deserialized via reflection.
-keep class com.revenuecat.purchases.models.PurchasesPackage { *; }
-keep class com.revenuecat.purchases.models.StoreTransaction { *; }
-keep class com.revenuecat.purchases.models.EntitlementInfos { *; }

# ─────────────────────────────────────────────────────────────────────
# 9. HTTP / Dio (networking)
# ─────────────────────────────────────────────────────────────────────
# Dio uses interceptors registered via reflection. Keep all
# interceptor implementations.
-keep class dio.** { *; }
-keep class **Interceptor { *; }
-keep @dio.Interceptor class * { *; }

# http package's BrowserClient uses reflection on Android.
-keep class io.flutter.plugins.http.** { *; }

# Certificate pinning (Phase 5) uses X509TrustManager extensions.
-keep class * implements javax.net.ssl.X509TrustManager { *; }
-keep class * implements javax.net.ssl.HostnameVerifier { *; }

# ─────────────────────────────────────────────────────────────────────
# 10. Hive (key-value storage)
# ─────────────────────────────────────────────────────────────────────
# Hive generates TypeAdapters that are registered via reflection.
-keep class * extends com.hivedb.TypeAdapter { *; }
-keep @com.hivedb.TypeRegister class * { *; }
-keep class **HiveTypeAdapter { *; }
-keep class **$TypeAdapter { *; }

# Hive's box internals.
-keep class com.hivedb.** { *; }
-keep class io.flutter.plugins.hive.** { *; }

# ─────────────────────────────────────────────────────────────────────
# 11. UUID / crypto (utility)
# ─────────────────────────────────────────────────────────────────────
# uuid package uses SecureRandom — keep the JCA provider.
-keep class java.security.SecureRandom { *; }

# crypto package (SHA-256, HMAC) — keep JCA implementations.
-keep class javax.crypto.** { *; }
-keep class java.security.MessageDigest { *; }

# ─────────────────────────────────────────────────────────────────────
# 12. Platform plugins (path_provider, etc.)
# ─────────────────────────────────────────────────────────────────────
# Most Flutter plugins use method channels + reflection to instantiate
# their Android-side classes. Keep all plugin registration classes.
-keep class io.flutter.plugins.pathprovider.** { *; }
-keep class io.flutter.plugins.sharedpreferences.** { *; }
-keep class io.flutter.plugins.url_launcher.** { *; }
-keep class io.flutter.plugins.localauth.** { *; }
-keep class io.flutter.plugins.audioplayers.** { *; }
-keep class io.flutter.plugins.filepicker.** { *; }
-keep class io.flutter.plugins.share.** { *; }
-keep class io.flutter.plugins.flutter_local_notifications.** { *; }
-keep class io.flutter.plugins.connectivity.** { *; }
-keep class io.flutter.plugins.deviceinfo.** { *; }
-keep class io.flutter.plugins.packageinfo.** { *; }
-keep class io.flutter.plugins.vibration.** { *; }

# ─────────────────────────────────────────────────────────────────────
# 13. Kotlin metadata (required by Flutter plugins written in Kotlin)
# ─────────────────────────────────────────────────────────────────────
# R8 can strip Kotlin metadata, which plugins use to detect Kotlin
# classes. Keep all @Metadata annotations.
-keep class kotlin.Metadata { *; }
-keepattributes RuntimeVisibleAnnotations,RuntimeVisibleParameterAnnotations,RuntimeVisibleTypeAnnotations

# ─────────────────────────────────────────────────────────────────────
# 14. Keep all native methods (JNI callbacks)
# ─────────────────────────────────────────────────────────────────────
-keepclasseswithmembernames class * {
    native <methods>;
}

# ─────────────────────────────────────────────────────────────────────
# 15. Keep enum values (used by Drift, Riverpod, Freezed)
# ─────────────────────────────────────────────────────────────────────
# R8 can inline enum values() calls, breaking switch statements that
# rely on enum ordinal stability.
-keepclassmembers enum * {
    public static **[] values();
    public static ** valueOf(java.lang.String);
}

# ─────────────────────────────────────────────────────────────────────
# 16. Keep Parcelable creators (used by some plugins for IPC)
# ─────────────────────────────────────────────────────────────────────
-keepclassmembers class * implements android.os.Parcelable {
    public static final android.os.Parcelable$Creator CREATOR;
}

# ─────────────────────────────────────────────────────────────────────
# 17. Keep R8 from warning about missing optional dependencies
# ─────────────────────────────────────────────────────────────────────
-dontwarn org.bouncycastle.**
-dontwarn org.conscrypt.**
-dontwarn org.openjsse.**

# ─────────────────────────────────────────────────────────────────────
# 18. Optimization passes (R8 fullMode)
# ─────────────────────────────────────────────────────────────────────
# These are R8-specific optimizations enabled by android.enableR8.fullMode=true.
# They run AFTER the keep-rules are applied, so they only touch code
# that's NOT kept.

# Inline small methods (saves ~50KB).
-allowaccessmodification

# Remove logging calls in release (Log.d, Log.v, Log.i — keep Log.w, Log.e).
# This removes debug logs that might leak sensitive info.
-assumenosideeffects class android.util.Log {
    public static *** d(...);
    public static *** v(...);
    public static *** i(...);
}

# Remove dart:developer calls (print() in Dart is routed through this).
-assumenosideeffects class io.flutter.Log {
    public static *** d(...);
    public static *** v(...);
}
