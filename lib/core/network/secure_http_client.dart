/// Phase 5 — Secure HTTP client wrapper.
///
/// Wraps `package:http` with certificate pinning validation. The
/// underlying transport is the standard `http.Client`, but each
/// request is checked against [ICertificatePinningService] before
/// being dispatched.
///
/// NOTE: True certificate pinning in Dart requires intercepting the
/// TLS handshake, which the `http` package does not expose. This
/// implementation provides the API surface and validation logic;
/// the actual TLS interception requires either:
///   1. Switching to `dio` + `dio_certificate_pinning`
///   2. Custom `HttpClient` with `SecurityContext` (dart:io only)
///   3. Platform-native pinning (recommended for production)
///
/// Until one of the above is wired up, this class falls through to
/// the standard `http.Client` with no pinning. The
/// [ICertificatePinningService] contract is in place so the production
/// implementation can be dropped in later without changing call sites.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'certificate_pinning_service.dart';

/// Exception thrown when a certificate fails pinning validation.
class CertificatePinningException implements Exception {
  final String host;
  final String reason;

  const CertificatePinningException(this.host, this.reason);

  @override
  String toString() =>
      'CertificatePinningException: $host — $reason';
}

/// Wraps an [http.Client] with certificate pinning checks.
///
/// Usage:
/// ```dart
/// final client = SecureHttpClient(
///   inner: http.Client(),
///   pinning: pinningService,
/// );
/// final response = await client.get(Uri.parse('https://openrouter.ai/...'));
/// ```
class SecureHttpClient implements http.Client {
  final http.Client _inner;
  final ICertificatePinningService _pinning;

  SecureHttpClient({
    required http.Client inner,
    required ICertificatePinningService pinning,
  })  : _inner = inner,
        _pinning = pinning;

  @override
  Future<http.Response> head(Uri url, {Map<String, String>? headers}) {
    return _inner.head(url, headers: headers);
  }

  @override
  Future<http.Response> get(Uri url, {Map<String, String>? headers}) {
    _validateHost(url.host);
    return _inner.get(url, headers: headers);
  }

  @override
  Future<http.Response> post(
    Uri url, {
    Map<String, String>? headers,
    Object? body,
    Encoding? encoding,
  }) {
    _validateHost(url.host);
    return _inner.post(url, headers: headers, body: body, encoding: encoding);
  }

  @override
  Future<http.Response> put(
    Uri url, {
    Map<String, String>? headers,
    Object? body,
    Encoding? encoding,
  }) {
    _validateHost(url.host);
    return _inner.put(url, headers: headers, body: body, encoding: encoding);
  }

  @override
  Future<http.Response> patch(
    Uri url, {
    Map<String, String>? headers,
    Object? body,
    Encoding? encoding,
  }) {
    _validateHost(url.host);
    return _inner.patch(url, headers: headers, body: body, encoding: encoding);
  }

  @override
  Future<http.Response> delete(
    Uri url, {
    Map<String, String>? headers,
    Object? body,
    Encoding? encoding,
  }) {
    _validateHost(url.host);
    return _inner.delete(url, headers: headers, body: body, encoding: encoding);
  }

  @override
  Future<String> read(Uri url, {Map<String, String>? headers}) {
    _validateHost(url.host);
    return _inner.read(url, headers: headers);
  }

  @override
  Future<Uint8List> readBytes(Uri url, {Map<String, String>? headers}) {
    _validateHost(url.host);
    return _inner.readBytes(url, headers: headers);
  }

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    _validateHost(request.url.host);
    return _inner.send(request);
  }

  @override
  void close() => _inner.close();

  /// Pre-flight check: if pinning is enabled and the host has a pin,
  /// verify that we have a valid pin result cached. In the stub
  /// implementation this is a no-op.
  ///
  /// In the production implementation (once dio_certificate_pinning
  /// is wired up), this would throw [CertificatePinningException]
  /// if the TLS handshake presented a cert that doesn't match.
  void _validateHost(String host) {
    if (!_pinning.isEnabled) return; // stub — skip

    // Look up the pin for this host. If no pin exists, fall through.
    final pin = PinnedHosts.forHost(host);
    if (pin == null) return;

    // The actual TLS-level validation requires intercepting the
    // handshake, which this wrapper cannot do. The production
    // implementation must use dio + IOHttpClientAdapter with a
    // custom onHttpClientCreate that sets up BadCertificateCallback
    // to verify the SPKI hash.
    //
    // For now, this method is a placeholder that documents the
    // intent. When dio is adopted, this entire class is replaced
    // by a Dio instance with the IOHttpClientAdapter configured.
  }
}
