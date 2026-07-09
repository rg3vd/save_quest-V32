/// Phase 5 — Play Integrity API root detection (Android, scaffolded).
///
/// Uses Google Play Integrity API to verify that:
///   - The app is the official Play Store version (not sideloaded)
///   - The device passes basic integrity (not rooted/emulator)
///   - The device meets device integrity (certified by Google)
///
/// NOTE: This file imports `play_integrity_api`, which requires:
///   1. Google Play Console project linked to the app
///   2. Play Integrity API enabled in Google Cloud Console
///   3. Firebase project (optional, for nonce generation)
///   4. Min Android API 24+ (Play Integrity requires Play Services 16+)
///
/// To enable in production:
///   1. Uncomment `play_integrity_api` in pubspec.yaml
///   2. Uncomment the imports and class body below
///   3. Configure Play Integrity in Google Play Console
///   4. Override [rootDetectionServiceProvider] in main.dart with this class
///
/// Tests use [StubRootDetectionService] and are unaffected.
library;

// import 'package:play_integrity_api/play_integrity_api.dart';
// import 'root_detection_service.dart';
//
// class PlayIntegrityRootDetectionService implements IRootDetectionService {
//   final PlayIntegrityApi _api;
//
//   PlayIntegrityRootDetectionService({PlayIntegrityApi? api})
//       : _api = api ?? PlayIntegrityApi();
//
//   @override
//   bool get isEnabled => true;
//
//   @override
//   Future<DeviceSecurityResult> checkDeviceSecurity() async {
//     try {
//       final token = await _api.requestIntegrityToken(
//         // In production, this nonce should be generated server-side
//         // and verified server-side to prevent replay attacks.
//         // For client-only checks, use a random local nonce.
//         nonce: _generateNonce(),
//       );
//
//       final verdict = await _api.verifyIntegrityToken(token);
//
//       final reasons = <CompromiseReason>{};
//
//       if (!verdict.meetsBasicIntegrity) {
//         reasons.add(CompromiseReason.playIntegrityFailed);
//       }
//       if (!verdict.meetsDeviceIntegrity) {
//         reasons.add(CompromiseReason.playIntegrityBasicOnly);
//       }
//
//       if (reasons.isEmpty) {
//         return const DeviceSecurityResult(
//           status: DeviceSecurityStatus.secure,
//         );
//       }
//
//       return DeviceSecurityResult(
//         status: DeviceSecurityStatus.compromised,
//         reasons: reasons,
//       );
//     } catch (e) {
//       // Treat any API error as "unknown" (block access for safety).
//       return const DeviceSecurityResult(
//         status: DeviceSecurityStatus.unknown,
//         reasons: {CompromiseReason.checkError},
//       );
//     }
//   }
//
//   String _generateNonce() {
//     final random = Random.secure();
//     final bytes = List<int>.generate(16, (_) => random.nextInt(256));
//     return base64Url.encode(bytes);
//   }
// }

/// Placeholder so the file compiles.
class PlayIntegrityRootDetectionServicePlaceholder {
  const PlayIntegrityRootDetectionServicePlaceholder();
}
