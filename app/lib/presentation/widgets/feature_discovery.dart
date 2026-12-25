import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_language.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../data/services/app_settings_service.dart';
import '../providers/app_providers.dart';

/// Pulsing attention hotspot (`open-ui 1964119478`) anchored to a control
/// until the user discovers the interaction or disables system animations.
class SpotlightHotspot extends StatefulWidget {
  const SpotlightHotspot({
    super.key,
    required this.active,
    required this.child,
    this.offset = const Offset(-2, 2),
  });

  final bool active;
  final Widget child;
  final Offset offset;

  @override
  State<SpotlightHotspot> createState() => _SpotlightHotspotState();
}

class _SpotlightHotspotState extends State<SpotlightHotspot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimation();
  }

  @override
  void didUpdateWidget(covariant SpotlightHotspot oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncAnimation();
  }

  void _syncAnimation() {
    final bool shouldAnimate =
        widget.active && !MediaQuery.disableAnimationsOf(context);
    if (shouldAnimate && !_pulse.isAnimating) {
      _pulse.repeat();
    } else if (!shouldAnimate && _pulse.isAnimating) {
      _pulse.stop();
      _pulse.value = 0;
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.active) {
      return widget.child;
    }
    final AppPalette palette = context.palette;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        widget.child,
        Positioned(
          top: widget.offset.dy,
          right: -widget.offset.dx,
          child: IgnorePointer(
            child: SizedBox(
              width: 18,
              height: 18,
              child: Center(
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (!reduceMotion)
                      AnimatedBuilder(
                        animation: _pulse,
                        builder: (BuildContext context, _) {
                          final double t = Curves.easeOut.transform(_pulse.value);
                          return Transform.scale(
                            scale: 0.7 + 0.9 * t,
                            child: Opacity(
                              opacity: (1 - t) * 0.75,
                              child: Container(
                                width: 16,
                                height: 16,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: palette.primary,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    Container(
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: palette.primary,
                        border: Border.all(
                          color: palette.surface,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Non-blocking, dismissible inline banner surfaced at the point of use and
/// persisted per [hintId] so users see helpful shortcuts cleanly once.
class ContextualHintBanner extends ConsumerWidget {
  const ContextualHintBanner({
    super.key,
    required this.hintId,
    required this.message,
    this.icon = Symbols.tips_and_updates,
  });

  final String hintId;
  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool dismissed = ref.watch(
      appSettingsProvider.select((AppSettings s) => s.isHintDismissed(hintId)),
    );
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return AnimatedSize(
      duration: AppDurations.resolve(context, const Duration(milliseconds: 200)),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: dismissed
          ? const SizedBox.shrink()
          : Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Material(
                color: palette.surfaceContainerLow,
                shape: RoundedRectangleBorder(
                  borderRadius: AppRadii.mdAll,
                  side: BorderSide(color: palette.outlineCard),
                ),
                clipBehavior: Clip.antiAlias,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.xs,
                    AppSpacing.xs,
                    AppSpacing.xs,
                  ),
                  child: Row(
                    children: [
                      Icon(icon, size: 17, color: palette.onPrimarySoft),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          message,
                          style: textTheme.labelSmall?.copyWith(
                            color: palette.onSurfaceVariant,
                            height: 1.35,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: context.tr('Dismiss tip', 'Tutup tips'),
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 48,
                        ),
                        padding: EdgeInsets.zero,
                        onPressed: () => ref
                            .read(appSettingsProvider.notifier)
                            .dismissHint(hintId),
                        icon: Icon(
                          Symbols.close,
                          size: 16,
                          color: palette.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}

/// One step of an interactive spotlight + coach-mark walkthrough.
class CoachMarkStep {
  const CoachMarkStep({
    required this.targetKey,
    required this.title,
    required this.description,
    this.icon = Symbols.auto_awesome,
    this.padding = const EdgeInsets.all(6),
    this.radius = 16,
  });

  final GlobalKey targetKey;
  final String title;
  final String description;
  final IconData icon;
  final EdgeInsets padding;
  final double radius;
}

/// Launches a step-by-step coach-mark tour pointing directly at mounted
/// [CoachMarkStep.targetKey] anchors with cutout spotlight + arrow bubble.
Future<void> showProductTourOverlay({
  required BuildContext context,
  required List<CoachMarkStep> steps,
  VoidCallback? onFinished,
}) async {
  if (steps.isEmpty) {
    return;
  }
  await Navigator.of(context, rootNavigator: true).push<void>(
    PageRouteBuilder<void>(
      opaque: false,
      barrierDismissible: false,
      transitionDuration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 220),
      reverseTransitionDuration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 160),
      pageBuilder: (BuildContext context, Animation<double> animation, _) {
        return _ProductTourOverlay(
          steps: steps,
          routeAnimation: animation,
        );
      },
    ),
  );
  onFinished?.call();
}

class _ProductTourOverlay extends StatefulWidget {
  const _ProductTourOverlay({
    required this.steps,
    required this.routeAnimation,
  });

  final List<CoachMarkStep> steps;
  final Animation<double> routeAnimation;

  @override
  State<_ProductTourOverlay> createState() => _ProductTourOverlayState();
}

class _ProductTourOverlayState extends State<_ProductTourOverlay>
    with SingleTickerProviderStateMixin {
  static const double _arrowHeight = 10;
  static const double _arrowWidth = 20;
  static const double _arrowOverlap = 1.5;
  static const double _spotlightGap = 14;

  int _index = 0;
  late final AnimationController _halo = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncHalo();
  }

  void _syncHalo() {
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion) {
      if (_halo.isAnimating) {
        _halo.stop();
      }
      _halo.value = 0.5;
    } else if (!_halo.isAnimating) {
      _halo.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _halo.dispose();
    super.dispose();
  }

  Rect? _anchorRect(CoachMarkStep step, Size screenSize) {
    final BuildContext? targetContext = step.targetKey.currentContext;
    if (targetContext == null) {
      return null;
    }
    final RenderObject? ro = targetContext.findRenderObject();
    if (ro is! RenderBox || !ro.attached || !ro.hasSize) {
      return null;
    }
    final Offset origin = ro.localToGlobal(Offset.zero);
    final Rect raw = Rect.fromLTRB(
      origin.dx - step.padding.left,
      origin.dy - step.padding.top,
      origin.dx + ro.size.width + step.padding.right,
      origin.dy + ro.size.height + step.padding.bottom,
    );
    final Rect visible = raw.intersect(Offset.zero & screenSize);
    if (visible.width <= 0 || visible.height <= 0) {
      return null;
    }
    return visible;
  }

  void _next() {
    if (_index + 1 >= widget.steps.length) {
      Navigator.of(context).pop();
      return;
    }
    setState(() => _index++);
  }

  void _previous() {
    if (_index > 0) {
      setState(() => _index--);
    }
  }

  Widget _buildBackdrop({
    required Rect? spotlight,
    required double radius,
    required Color scrimColor,
    required Color ringColor,
    required bool reduceMotion,
  }) {
    Widget paintFor(Rect? rect) {
      return AnimatedBuilder(
        animation: _halo,
        builder: (BuildContext context, _) {
          return CustomPaint(
            painter: _SpotlightBackdropPainter(
              spotlight: rect,
              radius: radius,
              scrimColor: scrimColor,
              ringColor: ringColor,
              pulse: reduceMotion ? 0.5 : _halo.value,
            ),
          );
        },
      );
    }

    return Positioned.fill(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {},
        child: spotlight == null
            ? paintFor(null)
            : TweenAnimationBuilder<Rect?>(
                tween: RectTween(begin: spotlight, end: spotlight),
                duration: reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 320),
                curve: Curves.easeOutCubic,
                builder: (BuildContext context, Rect? animated, _) {
                  return paintFor(animated);
                },
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final Size screenSize = MediaQuery.sizeOf(context);
    final EdgeInsets safe = MediaQuery.paddingOf(context);
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);

    final CoachMarkStep step = widget.steps[_index];
    final Rect? spotlight = _anchorRect(step, screenSize);
    final double cardWidth = math.min(
      340.0,
      screenSize.width - AppSpacing.pageMargin * 2,
    );
    final double safeTop = safe.top + AppSpacing.md;
    final double safeBottom = safe.bottom + AppSpacing.md;
    final double arrowReach = _arrowHeight - _arrowOverlap;
    final double belowTop = spotlight == null
        ? safeTop
        : spotlight.bottom + _spotlightGap + arrowReach;
    final double aboveBottom = spotlight == null
        ? safeBottom
        : (screenSize.height - spotlight.top) + _spotlightGap + arrowReach;
    final double belowSpace = screenSize.height - safeBottom - belowTop;
    final double aboveSpace = (screenSize.height - aboveBottom) - safeTop;

    bool placeBelow = true;
    if (spotlight != null) {
      const double desiredCardHeight = 228;
      final bool belowFits = belowSpace >= desiredCardHeight;
      final bool aboveFits = aboveSpace >= desiredCardHeight;
      if (belowFits && !aboveFits) {
        placeBelow = true;
      } else if (aboveFits && !belowFits) {
        placeBelow = false;
      } else if (!belowFits && !aboveFits) {
        placeBelow = belowSpace >= aboveSpace;
      } else {
        placeBelow = spotlight.center.dy < screenSize.height * 0.56;
      }
    }

    final double availableHeight = math.max(
      120.0,
      spotlight == null
          ? screenSize.height - safeTop - safeBottom
          : (placeBelow ? belowSpace : aboveSpace),
    );
    final double cardMaxHeight = math.min(
      screenSize.height - safeTop - safeBottom,
      availableHeight,
    );
    final double anchorX = spotlight?.center.dx ?? screenSize.width / 2;
    final double cardLeft = (anchorX - cardWidth / 2).clamp(
      AppSpacing.pageMargin,
      math.max(
        AppSpacing.pageMargin,
        screenSize.width - AppSpacing.pageMargin - cardWidth,
      ),
    );
    final double arrowCenterX = (anchorX - cardLeft).clamp(
      22.0,
      cardWidth - 22.0,
    );

    final double cardTop = belowTop.clamp(
      safeTop,
      math.max(safeTop, screenSize.height - safeBottom - 120),
    );
    final double cardBottom = aboveBottom.clamp(
      safeBottom,
      math.max(safeBottom, screenSize.height - safeTop - 120),
    );

    final Widget cardBody = Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: palette.surfaceCard,
        borderRadius: AppRadii.lgAll,
        border: Border.all(color: palette.primary, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: palette.primarySoft,
                  borderRadius: AppRadii.mdAll,
                ),
                child: Icon(
                  step.icon,
                  size: 20,
                  color: palette.onPrimarySoft,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  step.title,
                  style: textTheme.titleMedium?.copyWith(
                    color: palette.onSurface,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            step.description,
            style: textTheme.bodySmall?.copyWith(
              color: palette.onSurfaceVariant,
              height: 1.45,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              for (int i = 0; i < widget.steps.length; i++)
                AnimatedContainer(
                  duration: AppDurations.resolve(
                    context,
                    const Duration(milliseconds: 180),
                  ),
                  curve: Curves.easeOutCubic,
                  width: i == _index ? 18 : 6,
                  height: 6,
                  margin: const EdgeInsets.only(right: 5),
                  decoration: BoxDecoration(
                    color: i == _index
                        ? palette.primary
                        : palette.outlineSubtle,
                    borderRadius: BorderRadius.circular(AppRadii.full),
                  ),
                ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                '${_index + 1} / ${widget.steps.length}',
                style: textTheme.labelSmall?.copyWith(
                  color: palette.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                style: TextButton.styleFrom(
                  minimumSize: const Size(64, 48),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                  ),
                  foregroundColor: palette.onSurfaceVariant,
                ),
                child: Text(context.tr('Skip', 'Lewati')),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _next,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              child: Text(
                _index + 1 >= widget.steps.length
                    ? context.tr('Done', 'Selesai')
                    : context.tr('Next', 'Lanjut'),
              ),
            ),
          ),
        ],
      ),
    );

    final Widget constrainedCard = ConstrainedBox(
      constraints: BoxConstraints(maxHeight: cardMaxHeight),
      child: SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        child: cardBody,
      ),
    );

    final Widget cardWithArrow = Stack(
      clipBehavior: Clip.none,
      children: [
        constrainedCard,
        if (spotlight != null && placeBelow)
          Positioned(
            left: arrowCenterX - _arrowWidth / 2,
            top: -(_arrowHeight - _arrowOverlap),
            child: _ArrowTriangle(
              pointingUp: true,
              fill: palette.surfaceCard,
              border: palette.primary,
            ),
          ),
        if (spotlight != null && !placeBelow)
          Positioned(
            left: arrowCenterX - _arrowWidth / 2,
            bottom: -(_arrowHeight - _arrowOverlap),
            child: _ArrowTriangle(
              pointingUp: false,
              fill: palette.surfaceCard,
              border: palette.primary,
            ),
          ),
      ],
    );

    final Widget animatedCard = AnimatedSwitcher(
      duration: AppDurations.resolve(
        context,
        const Duration(milliseconds: 220),
      ),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (Widget? currentChild, List<Widget> previousChildren) {
        return Stack(
          alignment: Alignment.topCenter,
          children: <Widget>[...previousChildren, ?currentChild],
        );
      },
      transitionBuilder: (Widget child, Animation<double> animation) {
        if (reduceMotion) {
          return child;
        }
        final Offset start = placeBelow
            ? const Offset(0, 0.05)
            : const Offset(0, -0.05);
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(begin: start, end: Offset.zero).animate(
              CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
            ),
            child: child,
          ),
        );
      },
      child: KeyedSubtree(
        key: ValueKey<int>(_index),
        child: Semantics(
          container: true,
          liveRegion: true,
          child: cardWithArrow,
        ),
      ),
    );

    Widget positionedCard;
    if (spotlight == null) {
      positionedCard = Positioned.fill(
        child: Align(
          alignment: const Alignment(0, -0.12),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.pageMargin,
            ),
            child: SizedBox(width: cardWidth, child: animatedCard),
          ),
        ),
      );
    } else if (placeBelow) {
      positionedCard = Positioned(
        left: cardLeft,
        top: cardTop,
        width: cardWidth,
        child: animatedCard,
      );
    } else {
      positionedCard = Positioned(
        left: cardLeft,
        bottom: cardBottom,
        width: cardWidth,
        child: animatedCard,
      );
    }

    return PopScope<Object?>(
      canPop: _index == 0,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (didPop) {
          return;
        }
        _previous();
      },
      child: Material(
        type: MaterialType.transparency,
        child: FadeTransition(
          opacity: CurvedAnimation(
            parent: widget.routeAnimation,
            curve: Curves.easeOutCubic,
          ),
          child: Stack(
            children: [
              _buildBackdrop(
                spotlight: spotlight,
                radius: step.radius,
                scrimColor: palette.scrim.withValues(alpha: 0.78),
                ringColor: palette.primary,
                reduceMotion: reduceMotion,
              ),
              positionedCard,
            ],
          ),
        ),
      ),
    );
  }
}

class _SpotlightBackdropPainter extends CustomPainter {
  const _SpotlightBackdropPainter({
    required this.spotlight,
    required this.radius,
    required this.scrimColor,
    required this.ringColor,
    required this.pulse,
  });

  final Rect? spotlight;
  final double radius;
  final Color scrimColor;
  final Color ringColor;
  final double pulse;

  @override
  void paint(Canvas canvas, Size size) {
    final Path full = Path()..addRect(Offset.zero & size);
    if (spotlight == null) {
      canvas.drawPath(full, Paint()..color = scrimColor);
      return;
    }

    final RRect rrect = RRect.fromRectAndRadius(
      spotlight!,
      Radius.circular(radius),
    );
    final Path hole = Path()..addRRect(rrect);
    final Path overlay = Path.combine(PathOperation.difference, full, hole);
    canvas.drawPath(overlay, Paint()..color = scrimColor);

    final RRect haloRect = RRect.fromRectAndRadius(
      spotlight!.inflate(2.5 + 3.5 * pulse),
      Radius.circular(radius + 3),
    );
    canvas.drawRRect(
      haloRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = ringColor.withValues(alpha: 0.45 + 0.45 * (1 - pulse)),
    );
  }

  @override
  bool shouldRepaint(_SpotlightBackdropPainter oldDelegate) {
    return oldDelegate.spotlight != spotlight ||
        oldDelegate.radius != radius ||
        oldDelegate.pulse != pulse ||
        oldDelegate.scrimColor != scrimColor ||
        oldDelegate.ringColor != ringColor;
  }
}

class _ArrowTriangle extends StatelessWidget {
  const _ArrowTriangle({
    required this.pointingUp,
    required this.fill,
    required this.border,
  });

  final bool pointingUp;
  final Color fill;
  final Color border;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(20, 10),
      painter: _ArrowTrianglePainter(
        pointingUp: pointingUp,
        fill: fill,
        border: border,
      ),
    );
  }
}

class _ArrowTrianglePainter extends CustomPainter {
  const _ArrowTrianglePainter({
    required this.pointingUp,
    required this.fill,
    required this.border,
  });

  final bool pointingUp;
  final Color fill;
  final Color border;

  @override
  void paint(Canvas canvas, Size size) {
    final Path tri = Path();
    if (pointingUp) {
      tri
        ..moveTo(0, size.height)
        ..lineTo(size.width / 2, 0)
        ..lineTo(size.width, size.height)
        ..close();
    } else {
      tri
        ..moveTo(0, 0)
        ..lineTo(size.width / 2, size.height)
        ..lineTo(size.width, 0)
        ..close();
    }
    canvas.drawPath(tri, Paint()..color = fill);

    final Path edge = Path();
    if (pointingUp) {
      edge
        ..moveTo(0, size.height)
        ..lineTo(size.width / 2, 0)
        ..lineTo(size.width, size.height);
    } else {
      edge
        ..moveTo(0, 0)
        ..lineTo(size.width / 2, size.height)
        ..lineTo(size.width, 0);
    }
    canvas.drawPath(
      edge,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..strokeJoin = StrokeJoin.round
        ..color = border,
    );
  }

  @override
  bool shouldRepaint(_ArrowTrianglePainter oldDelegate) {
    return oldDelegate.pointingUp != pointingUp ||
        oldDelegate.fill != fill ||
        oldDelegate.border != border;
  }
}

/// Modal announcement sheet introducing CreamTask's visual highlights and
/// quick shortcuts on first launch/update or when opened from Settings.
/// Returns `true` when the user taps "Mulai tur singkat".
Future<bool> showWhatsNewSheet(BuildContext context) async {
  final AppPalette palette = context.palette;
  final TextTheme textTheme = Theme.of(context).textTheme;

  final bool? startTour = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: palette.surfaceCard,
    shape: const RoundedRectangleBorder(borderRadius: AppRadii.sheetTop),
    builder: (BuildContext sheetContext) {
      final List<({
        IconData icon,
        String title,
        String detail,
        Color bg,
        Color fg,
      })> highlights = [
        (
          icon: Symbols.dock_to_bottom,
          title: context.tr(
            'Center Dock & Hold +',
            'Dock Tengah & Tahan +',
          ),
          detail: context.tr(
            'The big + sits centered: tap for a new task, or hold it for quick Habit/Focus.',
            'Tombol + besar ada di tengah: ketuk untuk tugas baru, atau tahan untuk Kebiasaan/Fokus cepat.',
          ),
          bg: palette.primarySoft,
          fg: palette.onPrimarySoft,
        ),
        (
          icon: Symbols.auto_awesome,
          title: context.tr(
            'AI Capture & Pull to Add',
            'AI Magic & Tarik Bawah',
          ),
          detail: context.tr(
            'Type naturally or pull down from the top of Home to create a task quickly.',
            'Ketik kalimat bebas atau tarik layar Beranda ke bawah untuk tambah tugas instan.',
          ),
          bg: palette.tagLavender,
          fg: palette.onTagLavender,
        ),
        (
          icon: Symbols.touch_app,
          title: context.tr(
            'Swipe & Long-Press Cards',
            'Geser & Tekan-Tahan Kartu',
          ),
          detail: context.tr(
            'Swipe right to finish, swipe left to delete, or hold a task for quick actions.',
            'Geser kanan selesai, kiri hapus, atau tekan-tahan kartu untuk Prioritas, Besok & Fokus.',
          ),
          bg: palette.successSoft,
          fg: palette.onSuccessSoft,
        ),
        (
          icon: Symbols.timer,
          title: context.tr(
            'Pomodoro Focus & Save',
            'Timer Fokus Lebih Jelas',
          ),
          detail: context.tr(
            'Drag the ring to 12:00 or tap Finish to save focus minutes to Weekly Review.',
            'Putar dial ke jam 12:00 atau ketuk Selesai agar menit fokus tercatat di Tinjauan.',
          ),
          bg: palette.surfaceContainerLow,
          fg: palette.onSurface,
        ),
      ];

      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.pageMargin,
          AppSpacing.sm,
          AppSpacing.pageMargin,
          AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: palette.outlineSubtle,
                  borderRadius: BorderRadius.circular(AppRadii.full),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: palette.primary,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    Symbols.celebration,
                    color: palette.onPrimary,
                    size: 24,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr(
                          'Welcome to CreamTask',
                          'Fitur Baru CreamTask',
                        ),
                        style: textTheme.titleLarge?.copyWith(
                          color: palette.onSurface,
                        ),
                      ),
                      Text(
                        context.tr(
                          'Handy shortcuts designed to stay calm and clear.',
                          'Pintasan ringkas agar mengatur harimu makin mudah.',
                        ),
                        style: textTheme.bodySmall?.copyWith(
                          color: palette.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            for (final item in highlights)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: palette.surface,
                    borderRadius: AppRadii.mdAll,
                    border: Border.all(color: palette.outlineSubtle),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: item.bg,
                          borderRadius: AppRadii.smAll,
                        ),
                        child: Icon(item.icon, size: 20, color: item.fg),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.title,
                              style: textTheme.titleSmall?.copyWith(
                                color: palette.onSurface,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              item.detail,
                              style: textTheme.bodySmall?.copyWith(
                                color: palette.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: AppSpacing.sm),
            FilledButton.icon(
              onPressed: () => Navigator.of(sheetContext).pop(true),
              icon: const Icon(Symbols.explore, size: 18),
              label: Text(
                context.tr('Take quick tour (15s)', 'Mulai tur singkat (15d)'),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            TextButton(
              onPressed: () => Navigator.of(sheetContext).pop(false),
              child: Text(
                context.tr('Got it, start using', 'Mengerti, mulai pakai'),
              ),
            ),
          ],
        ),
      );
    },
  );
  return startTour == true;
}
