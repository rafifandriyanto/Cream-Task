import 'package:material_ui/material_ui.dart';

/// CreamTask colour tokens.
///
/// Every colour used by the app comes from this file. Never reference
/// `Colors.*` or raw hex values from widgets — use [AppColors] for the
/// canonical light tokens, or [AppPalette] / `context.palette` when the
/// value has to follow the active light/dark theme.
abstract final class AppColors {
  const AppColors._();

  // ── Light palette (DESIGN.md §1) ─────────────────────────────────────
  static const Color surface = Color(0xFFFFFBF0);
  static const Color surfaceCard = Color(0xFFFFFDF8);
  static const Color surfaceContainerLow = Color(0xFFFEF5E4);
  static const Color surfaceContainer = Color(0xFFF8ECDB);
  static const Color onSurface = Color(0xFF201B11);
  static const Color onSurfaceVariant = Color(0xFF5C5343);

  static const Color primary = Color(0xFFFFC107);
  static const Color onPrimary = Color(0xFF261A00);
  static const Color primarySoft = Color(0xFFFFF0C2);
  static const Color onPrimarySoft = Color(0xFF5B4300);

  static const Color success = Color(0xFF4CAF50);
  static const Color onSuccess = Color(0xFF333333);
  static const Color successSoft = Color(0xFFE3F5E4);
  static const Color onSuccessSoft = Color(0xFF1B5E20);

  static const Color danger = Color(0xFFC92A1D);
  static const Color onDanger = Color(0xFFFFFFFF);
  static const Color dangerSoft = Color(0xFFFDE8E6);
  static const Color onDangerSoft = Color(0xFF8C1D18);

  static const Color tagLavender = Color(0xFFEFE8FF);
  static const Color onTagLavender = Color(0xFF432A7A);

  static const Color outlineCard = Color(0xFFF5DFAF);
  static const Color outlineSubtle = Color(0xFFE6D9C2);
  static const Color trackNeutral = Color(0xFFEDE8DE);

  // ── Dark palette (DESIGN.md §1 + Settings screen) ────────────────────
  static const Color darkSurface = Color(0xFF1E1E1E);
  static const Color darkSurfaceCard = Color(0xFF282828);
  static const Color darkSurfaceContainerLow = Color(0xFF232323);
  static const Color darkSurfaceContainer = Color(0xFF2C2C2C);
  static const Color darkOnSurface = Color(0xFFF5F5F5);
  static const Color darkOnSurfaceVariant = Color(0xFFA8A8A8);

  static const Color darkPrimary = primary;
  static const Color darkOnPrimary = onPrimary;
  static const Color darkPrimarySoft = Color(0xFF3E2F00);
  static const Color darkOnPrimarySoft = Color(0xFFFFD65C);

  static const Color darkSuccess = success;
  static const Color darkOnSuccess = Color(0xFF10240F);
  static const Color darkSuccessSoft = Color(0xFF1E3320);
  static const Color darkOnSuccessSoft = Color(0xFFA5D6A7);

  static const Color darkDanger = Color(0xFFFF6B6B);
  static const Color darkOnDanger = Color(0xFF2B0A08);
  static const Color darkDangerSoft = Color(0xFF3A1F1C);
  static const Color darkOnDangerSoft = Color(0xFFFFB4A8);

  static const Color darkTagLavender = Color(0xFF2E2740);
  static const Color darkOnTagLavender = Color(0xFFD6C6FF);

  static const Color darkOutlineCard = Color(0xFF383838);
  static const Color darkOutlineSubtle = Color(0xFF2F2F2F);
  static const Color darkTrackNeutral = Color(0xFF3A3A3A);

  // ── Utility tokens ───────────────────────────────────────────────────
  static const Color transparent = Color(0x00000000);
  static const Color shadow = Color(0x1F000000);
  static const Color darkShadow = Color(0x66000000);
  static const Color scrim = Color(0x80000000);

  /// Warm pastel hexes persisted on user-created [Category] rows.
  static const List<String> categorySwatches = <String>[
    '#FFE0B2',
    '#FFF0C2',
    '#E3F5E4',
    '#EFE8FF',
    '#FDE8E6',
    '#F5DFAF',
  ];
}

/// Theme-aware semantic palette.
///
/// Registered as a [ThemeExtension] on both [ThemeData] instances so widgets
/// can read `context.palette.primary` and automatically get the correct
/// light/dark value.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.surface,
    required this.surfaceCard,
    required this.surfaceContainerLow,
    required this.surfaceContainer,
    required this.onSurface,
    required this.onSurfaceVariant,
    required this.primary,
    required this.onPrimary,
    required this.primarySoft,
    required this.onPrimarySoft,
    required this.success,
    required this.onSuccess,
    required this.successSoft,
    required this.onSuccessSoft,
    required this.danger,
    required this.onDanger,
    required this.dangerSoft,
    required this.onDangerSoft,
    required this.tagLavender,
    required this.onTagLavender,
    required this.outlineCard,
    required this.outlineSubtle,
    required this.trackNeutral,
    required this.shadow,
    required this.scrim,
  });

  static const AppPalette light = AppPalette(
    surface: AppColors.surface,
    surfaceCard: AppColors.surfaceCard,
    surfaceContainerLow: AppColors.surfaceContainerLow,
    surfaceContainer: AppColors.surfaceContainer,
    onSurface: AppColors.onSurface,
    onSurfaceVariant: AppColors.onSurfaceVariant,
    primary: AppColors.primary,
    onPrimary: AppColors.onPrimary,
    primarySoft: AppColors.primarySoft,
    onPrimarySoft: AppColors.onPrimarySoft,
    success: AppColors.success,
    onSuccess: AppColors.onSuccess,
    successSoft: AppColors.successSoft,
    onSuccessSoft: AppColors.onSuccessSoft,
    danger: AppColors.danger,
    onDanger: AppColors.onDanger,
    dangerSoft: AppColors.dangerSoft,
    onDangerSoft: AppColors.onDangerSoft,
    tagLavender: AppColors.tagLavender,
    onTagLavender: AppColors.onTagLavender,
    outlineCard: AppColors.outlineCard,
    outlineSubtle: AppColors.outlineSubtle,
    trackNeutral: AppColors.trackNeutral,
    shadow: AppColors.shadow,
    scrim: AppColors.scrim,
  );

  static const AppPalette dark = AppPalette(
    surface: AppColors.darkSurface,
    surfaceCard: AppColors.darkSurfaceCard,
    surfaceContainerLow: AppColors.darkSurfaceContainerLow,
    surfaceContainer: AppColors.darkSurfaceContainer,
    onSurface: AppColors.darkOnSurface,
    onSurfaceVariant: AppColors.darkOnSurfaceVariant,
    primary: AppColors.darkPrimary,
    onPrimary: AppColors.darkOnPrimary,
    primarySoft: AppColors.darkPrimarySoft,
    onPrimarySoft: AppColors.darkOnPrimarySoft,
    success: AppColors.darkSuccess,
    onSuccess: AppColors.darkOnSuccess,
    successSoft: AppColors.darkSuccessSoft,
    onSuccessSoft: AppColors.darkOnSuccessSoft,
    danger: AppColors.darkDanger,
    onDanger: AppColors.darkOnDanger,
    dangerSoft: AppColors.darkDangerSoft,
    onDangerSoft: AppColors.darkOnDangerSoft,
    tagLavender: AppColors.darkTagLavender,
    onTagLavender: AppColors.darkOnTagLavender,
    outlineCard: AppColors.darkOutlineCard,
    outlineSubtle: AppColors.darkOutlineSubtle,
    trackNeutral: AppColors.darkTrackNeutral,
    shadow: AppColors.darkShadow,
    scrim: AppColors.scrim,
  );

  final Color surface;
  final Color surfaceCard;
  final Color surfaceContainerLow;
  final Color surfaceContainer;
  final Color onSurface;
  final Color onSurfaceVariant;
  final Color primary;
  final Color onPrimary;
  final Color primarySoft;
  final Color onPrimarySoft;
  final Color success;
  final Color onSuccess;
  final Color successSoft;
  final Color onSuccessSoft;
  final Color danger;
  final Color onDanger;
  final Color dangerSoft;
  final Color onDangerSoft;
  final Color tagLavender;
  final Color onTagLavender;
  final Color outlineCard;
  final Color outlineSubtle;
  final Color trackNeutral;
  final Color shadow;
  final Color scrim;

  @override
  AppPalette copyWith({
    Color? surface,
    Color? surfaceCard,
    Color? surfaceContainerLow,
    Color? surfaceContainer,
    Color? onSurface,
    Color? onSurfaceVariant,
    Color? primary,
    Color? onPrimary,
    Color? primarySoft,
    Color? onPrimarySoft,
    Color? success,
    Color? onSuccess,
    Color? successSoft,
    Color? onSuccessSoft,
    Color? danger,
    Color? onDanger,
    Color? dangerSoft,
    Color? onDangerSoft,
    Color? tagLavender,
    Color? onTagLavender,
    Color? outlineCard,
    Color? outlineSubtle,
    Color? trackNeutral,
    Color? shadow,
    Color? scrim,
  }) {
    return AppPalette(
      surface: surface ?? this.surface,
      surfaceCard: surfaceCard ?? this.surfaceCard,
      surfaceContainerLow: surfaceContainerLow ?? this.surfaceContainerLow,
      surfaceContainer: surfaceContainer ?? this.surfaceContainer,
      onSurface: onSurface ?? this.onSurface,
      onSurfaceVariant: onSurfaceVariant ?? this.onSurfaceVariant,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      primarySoft: primarySoft ?? this.primarySoft,
      onPrimarySoft: onPrimarySoft ?? this.onPrimarySoft,
      success: success ?? this.success,
      onSuccess: onSuccess ?? this.onSuccess,
      successSoft: successSoft ?? this.successSoft,
      onSuccessSoft: onSuccessSoft ?? this.onSuccessSoft,
      danger: danger ?? this.danger,
      onDanger: onDanger ?? this.onDanger,
      dangerSoft: dangerSoft ?? this.dangerSoft,
      onDangerSoft: onDangerSoft ?? this.onDangerSoft,
      tagLavender: tagLavender ?? this.tagLavender,
      onTagLavender: onTagLavender ?? this.onTagLavender,
      outlineCard: outlineCard ?? this.outlineCard,
      outlineSubtle: outlineSubtle ?? this.outlineSubtle,
      trackNeutral: trackNeutral ?? this.trackNeutral,
      shadow: shadow ?? this.shadow,
      scrim: scrim ?? this.scrim,
    );
  }

  @override
  AppPalette lerp(covariant AppPalette? other, double t) {
    if (other == null) {
      return this;
    }
    return AppPalette(
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceCard: Color.lerp(surfaceCard, other.surfaceCard, t)!,
      surfaceContainerLow:
          Color.lerp(surfaceContainerLow, other.surfaceContainerLow, t)!,
      surfaceContainer:
          Color.lerp(surfaceContainer, other.surfaceContainer, t)!,
      onSurface: Color.lerp(onSurface, other.onSurface, t)!,
      onSurfaceVariant:
          Color.lerp(onSurfaceVariant, other.onSurfaceVariant, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      primarySoft: Color.lerp(primarySoft, other.primarySoft, t)!,
      onPrimarySoft: Color.lerp(onPrimarySoft, other.onPrimarySoft, t)!,
      success: Color.lerp(success, other.success, t)!,
      onSuccess: Color.lerp(onSuccess, other.onSuccess, t)!,
      successSoft: Color.lerp(successSoft, other.successSoft, t)!,
      onSuccessSoft: Color.lerp(onSuccessSoft, other.onSuccessSoft, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      onDanger: Color.lerp(onDanger, other.onDanger, t)!,
      dangerSoft: Color.lerp(dangerSoft, other.dangerSoft, t)!,
      onDangerSoft: Color.lerp(onDangerSoft, other.onDangerSoft, t)!,
      tagLavender: Color.lerp(tagLavender, other.tagLavender, t)!,
      onTagLavender: Color.lerp(onTagLavender, other.onTagLavender, t)!,
      outlineCard: Color.lerp(outlineCard, other.outlineCard, t)!,
      outlineSubtle: Color.lerp(outlineSubtle, other.outlineSubtle, t)!,
      trackNeutral: Color.lerp(trackNeutral, other.trackNeutral, t)!,
      shadow: Color.lerp(shadow, other.shadow, t)!,
      scrim: Color.lerp(scrim, other.scrim, t)!,
    );
  }
}

/// Convenience accessor for the active [AppPalette].
extension AppPaletteContext on BuildContext {
  AppPalette get palette =>
      Theme.of(this).extension<AppPalette>() ?? AppPalette.light;
}
