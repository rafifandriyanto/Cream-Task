import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_typography.dart';

/// Corner radii (DESIGN.md §3).
abstract final class AppRadii {
  const AppRadii._();

  static const double sm = 6;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double full = 999;

  static const BorderRadius smAll = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius mdAll = BorderRadius.all(Radius.circular(md));
  static const BorderRadius lgAll = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius xlAll = BorderRadius.all(Radius.circular(xl));
  static const BorderRadius sheetTop = BorderRadius.vertical(
    top: Radius.circular(xl),
  );
}

/// Spacing scale (DESIGN.md §3).
abstract final class AppSpacing {
  const AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double section = 24;
  static const double pageMargin = 20;
}

/// Motion tokens (DESIGN.md §4).
abstract final class AppDurations {
  const AppDurations._();

  static const Duration stateChange = Duration(milliseconds: 120);
  static const Duration progressFill = Duration(milliseconds: 250);
  static const Curve stateCurve = Curves.easeOut;
  static const Curve progressCurve = Cubic(0.2, 0, 0, 1);

  /// Collapses to an instant cut when the user turns animations off in the
  /// Android accessibility settings ("Remove animations").
  static Duration resolve(BuildContext context, Duration duration) {
    return MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : duration;
  }
}

/// Builds the light and dark [ThemeData] for CreamTask.
abstract final class AppTheme {
  const AppTheme._();

  static ThemeData get light => _build(AppPalette.light, Brightness.light);

  static ThemeData get dark => _build(AppPalette.dark, Brightness.dark);

  static ThemeData _build(AppPalette palette, Brightness brightness) {
    final ColorScheme scheme =
        ColorScheme(
          brightness: brightness,
          primary: palette.primary,
          onPrimary: palette.onPrimary,
          secondary: palette.success,
          onSecondary: palette.onSuccess,
          error: palette.danger,
          onError: palette.onDanger,
          surface: palette.surface,
          onSurface: palette.onSurface,
        ).copyWith(
          primaryContainer: palette.primarySoft,
          onPrimaryContainer: palette.onPrimarySoft,
          secondaryContainer: palette.successSoft,
          onSecondaryContainer: palette.onSuccessSoft,
          tertiary: palette.onTagLavender,
          onTertiary: palette.tagLavender,
          tertiaryContainer: palette.tagLavender,
          onTertiaryContainer: palette.onTagLavender,
          errorContainer: palette.dangerSoft,
          onErrorContainer: palette.onDangerSoft,
          surfaceContainerLowest: palette.surface,
          surfaceContainerLow: palette.surfaceContainerLow,
          surfaceContainer: palette.surfaceContainer,
          surfaceContainerHigh: palette.surfaceCard,
          surfaceContainerHighest: palette.surfaceContainer,
          onSurfaceVariant: palette.onSurfaceVariant,
          outline: palette.outlineCard,
          outlineVariant: palette.outlineSubtle,
          shadow: palette.shadow,
          scrim: palette.scrim,
          inverseSurface: palette.onSurface,
          onInverseSurface: palette.surface,
          inversePrimary: palette.primarySoft,
          surfaceTint: AppColors.transparent,
        );

    final TextTheme textTheme = AppTypography.textTheme.apply(
      bodyColor: palette.onSurface,
      displayColor: palette.onSurface,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: palette.surface,
      canvasColor: palette.surface,
      dividerColor: palette.outlineSubtle,
      iconTheme: IconThemeData(color: palette.onSurfaceVariant, size: 24),
      textTheme: textTheme,
      visualDensity: VisualDensity.standard,
      extensions: <ThemeExtension<dynamic>>[palette],

      // ── App bar ─────────────────────────────────────────────────────
      appBarTheme: AppBarThemeData(
        backgroundColor: palette.surface,
        foregroundColor: palette.onSurface,
        surfaceTintColor: AppColors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: AppTypography.headlineMd.copyWith(
          color: palette.onSurface,
        ),
        iconTheme: IconThemeData(color: palette.onSurface, size: 24),
        actionsIconTheme: IconThemeData(
          color: palette.onSurfaceVariant,
          size: 24,
        ),
      ),

      // ── Cards ───────────────────────────────────────────────────────
      cardTheme: CardThemeData(
        color: palette.surfaceCard,
        surfaceTintColor: AppColors.transparent,
        shadowColor: palette.shadow,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadii.mdAll,
          side: BorderSide(color: palette.outlineCard),
        ),
      ),

      // ── Dialogs ─────────────────────────────────────────────────────
      dialogTheme: DialogThemeData(
        backgroundColor: palette.surfaceCard,
        surfaceTintColor: AppColors.transparent,
        elevation: 0,
        barrierColor: palette.scrim,
        shape: const RoundedRectangleBorder(borderRadius: AppRadii.lgAll),
        iconColor: palette.onSurfaceVariant,
        titleTextStyle: AppTypography.headlineMd.copyWith(
          color: palette.onSurface,
        ),
        contentTextStyle: AppTypography.bodyMd.copyWith(
          color: palette.onSurfaceVariant,
        ),
      ),

      // ── Bottom sheets ───────────────────────────────────────────────
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: palette.surfaceCard,
        surfaceTintColor: AppColors.transparent,
        modalBackgroundColor: palette.surfaceCard,
        modalBarrierColor: palette.scrim,
        shadowColor: palette.shadow,
        elevation: 0,
        modalElevation: 0,
        showDragHandle: true,
        dragHandleColor: palette.outlineCard,
        dragHandleSize: const Size(40, 4),
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadii.sheetTop,
        ),
      ),

      // ── Buttons ─────────────────────────────────────────────────────
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: palette.primary,
          foregroundColor: palette.onPrimary,
          disabledBackgroundColor: palette.trackNeutral,
          disabledForegroundColor: palette.onSurfaceVariant,
          elevation: 0,
          minimumSize: const Size.fromHeight(52),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xl,
            vertical: AppSpacing.md,
          ),
          shape: const StadiumBorder(),
          textStyle: AppTypography.titleMd.copyWith(color: palette.onPrimary),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: palette.primary,
          foregroundColor: palette.onPrimary,
          disabledBackgroundColor: palette.trackNeutral,
          disabledForegroundColor: palette.onSurfaceVariant,
          elevation: 0,
          minimumSize: const Size.fromHeight(52),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xl,
            vertical: AppSpacing.md,
          ),
          shape: const StadiumBorder(),
          textStyle: AppTypography.titleMd.copyWith(color: palette.onPrimary),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: palette.onSurface,
          side: BorderSide(color: palette.outlineCard),
          minimumSize: const Size.fromHeight(52),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xl,
            vertical: AppSpacing.md,
          ),
          shape: const StadiumBorder(),
          textStyle: AppTypography.titleMd.copyWith(color: palette.onSurface),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: palette.onPrimarySoft,
          textStyle: AppTypography.labelMd,
        ),
      ),

      // ── Inputs ──────────────────────────────────────────────────────
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: palette.surfaceCard,
        isDense: false,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md + 2,
        ),
        hintStyle: AppTypography.bodyMd.copyWith(
          color: palette.onSurfaceVariant,
        ),
        labelStyle: AppTypography.bodySm.copyWith(
          color: palette.onSurfaceVariant,
        ),
        floatingLabelStyle: AppTypography.labelMd.copyWith(
          color: palette.onPrimarySoft,
        ),
        errorStyle: AppTypography.labelSm.copyWith(color: palette.danger),
        prefixIconColor: palette.onSurfaceVariant,
        suffixIconColor: palette.onSurfaceVariant,
        border: OutlineInputBorder(
          borderRadius: AppRadii.mdAll,
          borderSide: BorderSide(color: palette.outlineSubtle),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadii.mdAll,
          borderSide: BorderSide(color: palette.outlineSubtle),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadii.mdAll,
          borderSide: BorderSide(color: palette.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: AppRadii.mdAll,
          borderSide: BorderSide(color: palette.danger),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: AppRadii.mdAll,
          borderSide: BorderSide(color: palette.danger, width: 1.5),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: AppRadii.mdAll,
          borderSide: BorderSide(color: palette.outlineSubtle),
        ),
      ),

      // ── Chips / tags ────────────────────────────────────────────────
      chipTheme: ChipThemeData(
        backgroundColor: palette.surfaceContainerLow,
        selectedColor: palette.primarySoft,
        disabledColor: palette.trackNeutral,
        secondarySelectedColor: palette.successSoft,
        labelStyle: AppTypography.labelSm.copyWith(
          color: palette.onSurface,
        ),
        secondaryLabelStyle: AppTypography.labelSm.copyWith(
          color: palette.onSuccessSoft,
        ),
        side: BorderSide(color: palette.outlineCard),
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        labelPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
        showCheckmark: false,
        brightness: brightness,
        surfaceTintColor: AppColors.transparent,
        elevation: 0,
        pressElevation: 0,
      ),

      // ── Misc ────────────────────────────────────────────────────────
      dividerTheme: DividerThemeData(
        color: palette.outlineSubtle,
        thickness: 1,
        space: 1,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: palette.onSurfaceVariant,
        textColor: palette.onSurface,
        tileColor: AppColors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: AppRadii.mdAll),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: palette.primary,
        linearTrackColor: palette.trackNeutral,
        circularTrackColor: palette.trackNeutral,
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: palette.primary,
        foregroundColor: palette.onPrimary,
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
        shape: const RoundedRectangleBorder(borderRadius: AppRadii.xlAll),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: palette.surface,
        surfaceTintColor: AppColors.transparent,
        indicatorColor: palette.primarySoft,
        elevation: 0,
        height: 64,
        labelBehavior: NavigationDestinationLabelBehavior.onlyShowSelected,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final bool selected = states.contains(WidgetState.selected);
          return AppTypography.labelSm.copyWith(
            color: selected ? palette.onSurface : palette.onSurfaceVariant,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final bool selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? palette.onPrimarySoft : palette.onSurfaceVariant,
            size: 24,
          );
        }),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: palette.surface,
        selectedItemColor: palette.onPrimarySoft,
        unselectedItemColor: palette.onSurfaceVariant,
        selectedLabelStyle: AppTypography.labelSm,
        unselectedLabelStyle: AppTypography.labelSm,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: palette.onSurface,
        contentTextStyle: AppTypography.bodyMd.copyWith(
          color: palette.surface,
        ),
        actionTextColor: palette.primary,
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        insetPadding: const EdgeInsets.all(AppSpacing.lg),
        shape: const RoundedRectangleBorder(borderRadius: AppRadii.mdAll),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return palette.onPrimary;
          }
          return palette.onSurfaceVariant;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return palette.primary;
          }
          return palette.trackNeutral;
        }),
        trackOutlineColor: WidgetStatePropertyAll(AppColors.transparent),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: palette.onPrimarySoft,
        selectionColor: palette.primarySoft,
        selectionHandleColor: palette.primary,
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: palette.surfaceCard,
        surfaceTintColor: AppColors.transparent,
        headerBackgroundColor: palette.surfaceContainerLow,
        headerForegroundColor: palette.onSurface,
        dayForegroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return palette.onPrimary;
          }
          if (states.contains(WidgetState.disabled)) {
            return palette.onSurfaceVariant;
          }
          return palette.onSurface;
        }),
        dayBackgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return palette.primary;
          }
          return null;
        }),
        todayForegroundColor: WidgetStatePropertyAll(palette.onPrimarySoft),
        todayBorder: BorderSide(color: palette.primary),
        dividerColor: palette.outlineSubtle,
        shape: const RoundedRectangleBorder(borderRadius: AppRadii.xlAll),
        cancelButtonStyle: TextButton.styleFrom(
          foregroundColor: palette.onSurfaceVariant,
        ),
        confirmButtonStyle: TextButton.styleFrom(
          foregroundColor: palette.onPrimary,
          backgroundColor: palette.primary,
          shape: const StadiumBorder(),
        ),
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: palette.surfaceCard,
        dialBackgroundColor: palette.surfaceContainerLow,
        dialHandColor: palette.primary,
        dialTextColor: WidgetStateColor.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return palette.onPrimary;
          }
          return palette.onSurface;
        }),
        hourMinuteColor: WidgetStateColor.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return palette.primarySoft;
          }
          return palette.surfaceContainerLow;
        }),
        hourMinuteTextColor: WidgetStateColor.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return palette.onPrimarySoft;
          }
          return palette.onSurface;
        }),
        dayPeriodColor: WidgetStateColor.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return palette.primarySoft;
          }
          return palette.surface;
        }),
        dayPeriodTextColor: palette.onSurface,
        dayPeriodBorderSide: BorderSide(color: palette.outlineCard),
        entryModeIconColor: palette.onSurfaceVariant,
        shape: const RoundedRectangleBorder(borderRadius: AppRadii.xlAll),
        cancelButtonStyle: TextButton.styleFrom(
          foregroundColor: palette.onSurfaceVariant,
        ),
        confirmButtonStyle: TextButton.styleFrom(
          foregroundColor: palette.onPrimary,
          backgroundColor: palette.primary,
          shape: const StadiumBorder(),
        ),
      ),
    );
  }
}
