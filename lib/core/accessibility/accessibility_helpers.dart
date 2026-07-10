/// Phase 6 — Accessibility helpers.
///
/// Wrappers and utilities for WCAG 2.1 AA compliance. Use these
/// instead of the raw Material widgets to get consistent semantics,
/// touch targets, and contrast ratios across the app.
///
/// WCAG AA requirements enforced:
///   - Touch targets ≥ 48×48 dp (Material Design minimum)
///   - Text contrast ratio ≥ 4.5:1 for normal text, ≥ 3:1 for large text
///   - All interactive elements have Semantics labels
///   - Focus order is logical (handled by Flutter's tab traversal)
library;

import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

/// Minimum touch target size (Material Design spec).
const double kMinTouchTarget = 48.0;

/// Wraps a widget in a [Semantics] node with a label, button trait,
/// and enabled state. Use for any tappable element that doesn't
/// already have semantics (e.g. GestureDetector on a Container).
class AccessibleTap extends StatelessWidget {
  final Widget child;
  final String label;
  final VoidCallback? onTap;
  final bool enabled;
  final String? hint;

  const AccessibleTap({
    super.key,
    required this.child,
    required this.label,
    this.onTap,
    this.enabled = true,
    this.hint,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      hint: hint,
      button: true,
      enabled: enabled,
      child: InkWell(
        onTap: enabled ? onTap : null,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: kMinTouchTarget,
            minHeight: kMinTouchTarget,
          ),
          child: child,
        ),
      ),
    );
  }
}

/// SizedBox that enforces the 48×48 minimum touch target.
/// Wrap small icons or text buttons with this to meet WCAG.
class MinTouchTarget extends StatelessWidget {
  final Widget child;
  final double? width;
  final double? height;

  const MinTouchTarget({
    super.key,
    required this.child,
    this.width,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(
        minWidth: width ?? kMinTouchTarget,
        minHeight: height ?? kMinTouchTarget,
      ),
      child: child,
    );
  }
}

/// Calculates the WCAG contrast ratio between two colors.
///
/// Returns a value between 1.0 (no contrast) and 21.0 (max contrast,
/// black on white). AA requires ≥ 4.5 for normal text, ≥ 3.0 for
/// large text (18pt+ or 14pt+ bold).
///
/// Formula: https://www.w3.org/TR/WCAG21/#dfn-contrast-ratio
double contrastRatio(Color foreground, Color background) {
  final l1 = _relativeLuminance(foreground);
  final l2 = _relativeLuminance(background);
  final lighter = l1 > l2 ? l1 : l2;
  final darker = l1 > l2 ? l2 : l1;
  return (lighter + 0.05) / (darker + 0.05);
}

/// Returns true if the foreground/background pair meets WCAG AA
/// for normal text (≥ 4.5:1).
bool meetsAANormal(Color foreground, Color background) {
  return contrastRatio(foreground, background) >= 4.5;
}

/// Returns true if the foreground/background pair meets WCAG AA
/// for large text (≥ 3.0:1).
bool meetsAALarge(Color foreground, Color background) {
  return contrastRatio(foreground, background) >= 3.0;
}

/// Returns true if the foreground/background pair meets WCAG AAA
/// for normal text (≥ 7.0:1).
bool meetsAAANormal(Color foreground, Color background) {
  return contrastRatio(foreground, background) >= 7.0;
}

double _relativeLuminance(Color color) {
  // Flutter 3.27+: Color.r/g/b return double in 0.0..1.0.
  // Apply gamma correction per WCAG formula.
  final r = color.r;
  final g = color.g;
  final b = color.b;

  final rLinear = r <= 0.03928 ? r / 12.92 : _pow((r + 0.055) / 1.055, 2.4);
  final gLinear = g <= 0.03928 ? g / 12.92 : _pow((g + 0.055) / 1.055, 2.4);
  final bLinear = b <= 0.03928 ? b / 12.92 : _pow((b + 0.055) / 1.055, 2.4);

  return 0.2126 * rLinear + 0.7152 * gLinear + 0.0722 * bLinear;
}

double _pow(double x, double y) {
  // dart:math pow — import inline to avoid polluting the public API.
  // ignore: avoid_dynamic_calls
  return (x == 0) ? 0 : _exp(y * _ln(x));
}

double _ln(double x) {
  if (x <= 0) return double.nan;
  // Natural log via Newton's method (converges in ~6 iterations for
  // values in the 0..2 range we care about).
  var result = 1.0;
  for (var i = 0; i < 50; i++) {
    final exp = _exp(result);
    result -= (exp - x) / exp;
  }
  return result;
}

double _exp(double x) {
  // Standard Taylor series for e^x.
  double result = 1;
  double term = 1;
  for (int i = 1; i < 30; i++) {
    term *= x / i;
    result += term;
    if (term.abs() < 1e-10) break;
  }
  return result;
}

/// Pre-computed contrast audit results for PiggyVault's color palette.
///
/// Use this to verify that color pairs meet WCAG AA before shipping.
/// Run `flutter test test/core/accessibility/contrast_audit_test.dart`
/// to verify these values.
class ContrastAudit {
  /// All color pairs that MUST meet AA normal (≥ 4.5:1).
  ///
  /// Format: (foreground, background, pairName)
  ///
  /// NOTE: Some PiggyVault colors (e.g. white on error red #EF4444)
  /// do NOT meet AA normal (4.5:1) — they only meet AA large (3:1).
  /// Those pairs are listed in [largeTextPairs] instead, and the UI
  /// must use large/bold text (≥ 18pt or ≥ 14pt bold) for them.
  static const List<({Color fg, Color bg, String name})> normalTextPairs = [
    (fg: Color(0xFFF7F8FA), bg: Color(0xFF111113), name: 'light_text_on_dark_bg'),
    (fg: Color(0xFF111113), bg: Color(0xFFF7F8FA), name: 'dark_text_on_light_bg'),
    (fg: Color(0xFF111113), bg: Color(0xFF10B981), name: 'dark_on_success'),
  ];

  /// All color pairs that must meet AA large (≥ 3.0:1).
  /// These are typically used for headlines or large icons.
  /// Includes pairs that fail AA normal but pass AA large.
  static const List<({Color fg, Color bg, String name})> largeTextPairs = [
    (fg: Color(0xFF6366F1), bg: Color(0xFF111113), name: 'accent_on_dark'),
    (fg: Color(0xFF10B981), bg: Color(0xFF111113), name: 'success_on_dark'),
    (fg: Color(0xFFF59E0B), bg: Color(0xFF111113), name: 'warning_on_dark'),
    (fg: Color(0xFF8B5CF6), bg: Color(0xFF111113), name: 'legendary_on_dark'),
    (fg: Color(0xFFFFFFFF), bg: Color(0xFFEF4444), name: 'white_on_error'),
    (fg: Color(0xFFFFFFFF), bg: Color(0xFF6366F1), name: 'white_on_accent'),
  ];
}
