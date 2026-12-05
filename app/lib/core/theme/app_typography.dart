import 'package:material_ui/material_ui.dart';

/// CreamTask typography scale (DESIGN.md §2).
///
/// Headlines and titles use bundled Red Hat Display, body/label text uses
/// Instrument Sans, and monospaced values use Spline Sans Mono.
abstract final class AppTypography {
  const AppTypography._();

  static const String displayFontFamily = 'RedHatDisplay';
  static const String bodyFontFamily = 'InstrumentSans';
  static const String monoFontFamily = 'SplineSansMono';

  // ── Headline ─────────────────────────────────────────────────────────
  /// `headline-lg` — 28/34, weight 700, tracking -0.25.
  static const TextStyle headlineLg = TextStyle(
    fontFamily: displayFontFamily,
    fontSize: 28,
    height: 34 / 28,
    letterSpacing: -0.25,
    fontWeight: FontWeight.w700,
  );

  /// `headline-lg-mobile` — 22/28, weight 700, tracking -0.2.
  static const TextStyle headlineLgMobile = TextStyle(
    fontFamily: displayFontFamily,
    fontSize: 22,
    height: 28 / 22,
    letterSpacing: -0.2,
    fontWeight: FontWeight.w700,
  );

  /// `headline-md` — 18/24, weight 600, tracking -0.1.
  static const TextStyle headlineMd = TextStyle(
    fontFamily: displayFontFamily,
    fontSize: 18,
    height: 24 / 18,
    letterSpacing: -0.1,
    fontWeight: FontWeight.w600,
  );

  // ── Title ────────────────────────────────────────────────────────────
  /// `title-md` — 16/22, weight 600.
  static const TextStyle titleMd = TextStyle(
    fontFamily: displayFontFamily,
    fontSize: 16,
    height: 22 / 16,
    letterSpacing: 0,
    fontWeight: FontWeight.w600,
  );

  static const TextStyle titleLg = TextStyle(
    fontFamily: displayFontFamily,
    fontSize: 18,
    height: 24 / 18,
    letterSpacing: -0.1,
    fontWeight: FontWeight.w600,
  );

  // ── Body ─────────────────────────────────────────────────────────────
  /// `body-md` — 14/20, weight 400.
  static const TextStyle bodyMd = TextStyle(
    fontFamily: bodyFontFamily,
    fontSize: 14,
    height: 20 / 14,
    letterSpacing: 0,
    fontWeight: FontWeight.w400,
  );

  /// `body-sm` — 13/18, weight 500.
  static const TextStyle bodySm = TextStyle(
    fontFamily: bodyFontFamily,
    fontSize: 13,
    height: 18 / 13,
    letterSpacing: 0,
    fontWeight: FontWeight.w500,
  );

  // ── Label ────────────────────────────────────────────────────────────
  /// `label-md` — 12/16, weight 600, tracking 0.1.
  static const TextStyle labelMd = TextStyle(
    fontFamily: bodyFontFamily,
    fontSize: 12,
    height: 16 / 12,
    letterSpacing: 0.1,
    fontWeight: FontWeight.w600,
  );

  /// `label-sm` — 11/14, weight 600, tracking 0.15.
  static const TextStyle labelSm = TextStyle(
    fontFamily: bodyFontFamily,
    fontSize: 11,
    height: 14 / 11,
    letterSpacing: 0.15,
    fontWeight: FontWeight.w600,
  );

  // ── Mono ─────────────────────────────────────────────────────────────
  /// `mono-sm` — 12/16, weight 500. Used for times and tabular values.
  static const TextStyle monoSm = TextStyle(
    fontFamily: monoFontFamily,
    fontSize: 12,
    height: 16 / 12,
    letterSpacing: 0,
    fontWeight: FontWeight.w500,
  );

  /// Material [TextTheme] mapped onto the CreamTask scale.
  static const TextTheme textTheme = TextTheme(
    headlineLarge: headlineLg,
    headlineMedium: headlineLgMobile,
    headlineSmall: headlineMd,
    titleLarge: titleLg,
    titleMedium: titleMd,
    bodyMedium: bodyMd,
    bodySmall: bodySm,
    labelMedium: labelMd,
    labelSmall: labelSm,
  );
}
