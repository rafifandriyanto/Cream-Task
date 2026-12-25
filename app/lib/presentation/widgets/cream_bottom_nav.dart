import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_language.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../screens/habits/habits_screen.dart';
import '../screens/task/add_task_screen.dart';
import 'feature_discovery.dart';
import 'interactive_focus_ring.dart';

/// Shared Hero tag connecting [CreamBottomNav]'s add button to [AddTaskScreen].
const String newTaskHeroTag = 'cream-new-task-hero';

const double _addButtonDiameter = 72;
const double _addButtonRing = 4;
const double _addButtonOuter = _addButtonDiameter + _addButtonRing * 2;
const double _dockBarTopInset = 18;
const double _dockCenterGap = 84;

Widget _newTaskHeroShuttle(
  BuildContext flightContext,
  Animation<double> animation,
  HeroFlightDirection flightDirection,
  BuildContext fromHeroContext,
  BuildContext toHeroContext,
) {
  final bool involvesAddSheet =
      toHeroContext.findAncestorWidgetOfExactType<AddTaskScreen>() != null ||
      fromHeroContext.findAncestorWidgetOfExactType<AddTaskScreen>() != null;
  if (!involvesAddSheet) {
    final Hero source = (flightDirection == HeroFlightDirection.push
        ? toHeroContext
        : fromHeroContext)
        .widget as Hero;
    return Material(type: MaterialType.transparency, child: source.child);
  }

  final AppPalette palette = flightContext.palette;
  final Animation<double> curved = CurvedAnimation(
    parent: animation,
    curve: const Cubic(0.2, 0, 0, 1),
  );
  return Material(
    type: MaterialType.transparency,
    child: AnimatedBuilder(
      animation: curved,
      builder: (BuildContext context, _) {
        final double t = curved.value;
        final Color fill = Color.lerp(palette.primary, palette.surface, t)!;
        final BorderRadius radius = BorderRadius.lerp(
          BorderRadius.circular(_addButtonOuter / 2),
          AppRadii.sheetTop,
          t,
        )!;
        return DecoratedBox(
          decoration: BoxDecoration(
            color: fill,
            borderRadius: radius,
            border: Border.all(
              color: palette.outlineSubtle.withValues(alpha: t * 0.8),
            ),
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: Center(
              child: Opacity(
                opacity: (1 - t * 2.8).clamp(0.0, 1.0),
                child: Icon(
                  Symbols.add,
                  size: 34,
                  color: palette.onPrimary,
                ),
              ),
            ),
          ),
        );
      },
    ),
  );
}

/// Center-dock bottom bar (`open-ui 1551272824` + `1207517234` + `1637014975`):
/// a generous warm-cream capsule holds the 4 daily tabs split around the
/// largest, friendliest control in the app: a raised amber `+` creation button
/// centered over the dock.
class CreamBottomNav extends StatefulWidget {
  const CreamBottomNav({
    super.key,
    required this.activeIndex,
    this.onTabSelected,
    this.onAddTap,
    this.compactListenable,
    this.addButtonKey,
    this.showAddHotspot = false,
    this.onHotspotDismissed,
  });

  /// `0` Today, `1` Calendar, `2` Habits, `3` Review.
  final int activeIndex;
  final ValueChanged<int>? onTabSelected;
  final VoidCallback? onAddTap;

  /// Optional scroll-driven flag collapsing tab labels on downward scroll.
  final ValueListenable<bool>? compactListenable;
  final GlobalKey? addButtonKey;
  final bool showAddHotspot;
  final VoidCallback? onHotspotDismissed;

  /// Bottom scroll clearance screens need when `extendBody: true`.
  static const double scrollClearance = 128;

  @override
  State<CreamBottomNav> createState() => _CreamBottomNavState();
}

class _CreamBottomNavState extends State<CreamBottomNav>
    with SingleTickerProviderStateMixin {
  static int? _lastActiveIndex;
  static const int _tabCount = 4;
  static final SpringDescription _spring = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 460,
    ratio: 0.92,
  );
  static const Tolerance _springTolerance = Tolerance(
    distance: 0.002,
    velocity: 0.01,
  );

  late final AnimationController _slideController = AnimationController.unbounded(
    vsync: this,
    value: (_lastActiveIndex ?? widget.activeIndex).clamp(0, _tabCount - 1).toDouble(),
  );
  bool _initializedSlide = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initializedSlide) {
      return;
    }
    _initializedSlide = true;
    final int target = widget.activeIndex.clamp(0, _tabCount - 1);
    final int? previous = _lastActiveIndex;
    _lastActiveIndex = target;

    if (previous == null ||
        previous == target ||
        MediaQuery.disableAnimationsOf(context)) {
      _slideController.value = target.toDouble();
      return;
    }
    _slideController.animateWith(
      SpringSimulation(
        _spring,
        previous.clamp(0, _tabCount - 1).toDouble(),
        target.toDouble(),
        0,
        tolerance: _springTolerance,
      ),
    );
  }

  @override
  void didUpdateWidget(covariant CreamBottomNav oldWidget) {
    super.didUpdateWidget(oldWidget);
    final int target = widget.activeIndex.clamp(0, _tabCount - 1);
    _lastActiveIndex = target;
    if (oldWidget.activeIndex == widget.activeIndex) {
      return;
    }
    if (MediaQuery.disableAnimationsOf(context)) {
      _slideController.value = target.toDouble();
      return;
    }
    _slideController.animateWith(
      SpringSimulation(
        _spring,
        _slideController.value,
        target.toDouble(),
        _slideController.velocity,
        tolerance: _springTolerance,
      ),
    );
  }

  @override
  void dispose() {
    _slideController.dispose();
    super.dispose();
  }

  void _selectTab(int index) {
    _lastActiveIndex = index;
    if (widget.onTabSelected != null) {
      widget.onTabSelected!(index);
      return;
    }
    if (index == widget.activeIndex) {
      return;
    }
    final GoRouter? router = GoRouter.maybeOf(context);
    if (router == null) {
      return;
    }
    final String route = switch (index) {
      0 => AppRoutes.home,
      1 => AppRoutes.calendar,
      2 => AppRoutes.habits,
      _ => AppRoutes.review,
    };
    router.go(route);
  }

  void _triggerAdd() {
    if (widget.onAddTap != null) {
      widget.onAddTap!();
      return;
    }
    GoRouter.maybeOf(context)?.push(AppRoutes.taskNew);
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final Animation<double>? routeSecondary =
        ModalRoute.of(context)?.secondaryAnimation;

    final List<({IconData icon, String label})> tabs = [
      (icon: Symbols.today, label: context.tr('Today', 'Hari ini')),
      (icon: Symbols.calendar_month, label: context.tr('Calendar', 'Kalender')),
      (icon: Symbols.eco, label: context.tr('Habits', 'Kebiasaan')),
      (icon: Symbols.insights, label: context.tr('Review', 'Tinjauan')),
    ];

    Widget buildDockTabs(bool compact) {
      final BorderRadius pillRadius = BorderRadius.circular(AppRadii.full);
      return LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final double tabWidth =
              (constraints.maxWidth - _dockCenterGap) / _tabCount;
          double slotLeft(double position) {
            final int index = position.floor().clamp(0, _tabCount - 1);
            final int next = (index + 1).clamp(0, _tabCount - 1);
            final double fraction = position - index;
            double base(int slot) =>
                slot * tabWidth + (slot >= 2 ? _dockCenterGap : 0);
            return base(index) + (base(next) - base(index)) * fraction;
          }

          return Stack(
            children: [
              Positioned.fill(
                child: RepaintBoundary(
                  child: AnimatedBuilder(
                    animation: _slideController,
                    builder: (BuildContext context, Widget? child) {
                      final double pos = _slideController.value.clamp(
                        0.0,
                        (_tabCount - 1).toDouble(),
                      );
                      return Stack(
                        children: [
                          Positioned(
                            left: slotLeft(pos) + 1,
                            top: 0,
                            bottom: 0,
                            width: math.max(0, tabWidth - 2),
                            child: child!,
                          ),
                        ],
                      );
                    },
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: palette.primarySoft,
                        borderRadius: pillRadius,
                      ),
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  for (int i = 0; i < tabs.length; i++) ...[
                    // Keep the middle clear for the docked `+` button.
                    if (i == 2) const SizedBox(width: _dockCenterGap),
                    Expanded(
                      child: _DockTabButton(
                        icon: tabs[i].icon,
                        label: tabs[i].label,
                        selected: widget.activeIndex == i,
                        compact: compact,
                        palette: palette,
                        textTheme: textTheme,
                        onTap: () => _selectTab(i),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          );
        },
      );
    }

    Widget buildBar(bool compact) {
      final BorderRadius pillRadius = BorderRadius.circular(AppRadii.full);
      return SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          0,
          AppSpacing.md,
          AppSpacing.sm,
        ),
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.topCenter,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: _dockBarTopInset),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: palette.surfaceCard,
                  borderRadius: pillRadius,
                  border: Border.all(color: palette.outlineCard),
                ),
                child: Material(
                  type: MaterialType.transparency,
                  borderRadius: pillRadius,
                  clipBehavior: Clip.antiAlias,
                  child: Padding(
                    // Keep the capsule height steady in compact mode so the
                    // centered + button keeps its 4dp breathing room below.
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 6,
                    ),
                    child: buildDockTabs(compact),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 0,
              child: SpotlightHotspot(
                active: widget.showAddHotspot,
                offset: const Offset(-3, 5),
                child: _SplitAddButton(
                  key: widget.addButtonKey,
                  palette: palette,
                  reduceMotion: reduceMotion,
                  onTap: () {
                    widget.onHotspotDismissed?.call();
                    _triggerAdd();
                  },
                  onLongPressCompleted: widget.onHotspotDismissed,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final Widget dock = widget.compactListenable == null
        ? buildBar(false)
        : ValueListenableBuilder<bool>(
            valueListenable: widget.compactListenable!,
            builder: (BuildContext context, bool compact, _) =>
                buildBar(compact),
          );

    if (routeSecondary == null || reduceMotion) {
      return dock;
    }

    // Calendar 1637014975: softly fade & slide dock down when a detail route covers it.
    return AnimatedBuilder(
      animation: routeSecondary,
      builder: (BuildContext context, Widget? child) {
        final double t = routeSecondary.value;
        if (t <= 0) {
          return child!;
        }
        return IgnorePointer(
          ignoring: t > 0.05,
          child: Opacity(
            opacity: (1 - t * 1.5).clamp(0.0, 1.0),
            child: Transform.translate(
              offset: Offset(0, 14 * t),
              child: child,
            ),
          ),
        );
      },
      child: dock,
    );
  }
}

class _DockTabButton extends StatelessWidget {
  const _DockTabButton({
    required this.icon,
    required this.label,
    required this.selected,
    required this.compact,
    required this.palette,
    required this.textTheme,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final bool compact;
  final AppPalette palette;
  final TextTheme textTheme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color foreground =
        selected ? palette.onPrimarySoft : palette.onSurfaceVariant;

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadii.full),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 52, minHeight: 54),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, fill: selected ? 1 : 0, size: 23, color: foreground),
                AnimatedSize(
                  duration: AppDurations.resolve(
                    context,
                    const Duration(milliseconds: 160),
                  ),
                  curve: Curves.easeOutCubic,
                  child: compact
                      ? const SizedBox.shrink()
                      : Padding(
                          padding: const EdgeInsets.only(top: 3),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              label,
                              maxLines: 1,
                              style: (textTheme.labelSmall ?? const TextStyle())
                                  .copyWith(
                                    fontSize: 12,
                                    color: foreground,
                                    fontWeight: selected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                            ),
                          ),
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

class _SplitAddButton extends StatefulWidget {
  const _SplitAddButton({
    super.key,
    required this.palette,
    required this.reduceMotion,
    required this.onTap,
    this.onLongPressCompleted,
  });

  final AppPalette palette;
  final bool reduceMotion;
  final VoidCallback onTap;
  final VoidCallback? onLongPressCompleted;

  @override
  State<_SplitAddButton> createState() => _SplitAddButtonState();
}

class _SplitAddButtonState extends State<_SplitAddButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 70),
  );
  late final Animation<double> _scale = Tween<double>(begin: 1, end: 0.94).animate(
    CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTap() {
    if (!widget.reduceMotion) {
      _controller.forward(from: 0).whenComplete(() {
        if (mounted) {
          _controller.reverse();
        }
      });
    }
    widget.onTap();
  }

  Future<void> _openQuickCreateDock() async {
    final RenderObject? ro = context.findRenderObject();
    if (ro is! RenderBox) {
      return;
    }
    widget.onLongPressCompleted?.call();
    HapticFeedback.mediumImpact();
    final Rect anchorRect = ro.localToGlobal(Offset.zero) & ro.size;
    final _QuickCreateChoice? choice =
        await Navigator.of(context, rootNavigator: true)
            .push<_QuickCreateChoice>(
              _QuickCreateDockRoute(
                anchorRect: anchorRect,
                reduceMotion: widget.reduceMotion,
              ),
            );
    if (!mounted || choice == null) {
      return;
    }
    switch (choice) {
      case _QuickCreateChoice.task:
        widget.onTap();
      case _QuickCreateChoice.habit:
        await showCreateHabitDialog(context);
      case _QuickCreateChoice.focus:
        await showFocusSessionSheet(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = widget.palette;
    // Keep drop shadow OUTSIDE Material so it never darkens palette.primary.
    return Semantics(
      button: true,
      label: context.tr('New task', 'Tugas baru'),
      child: HeroMode(
        enabled: !widget.reduceMotion,
        child: Hero(
          tag: newTaskHeroTag,
          flightShuttleBuilder: _newTaskHeroShuttle,
          child: ScaleTransition(
            scale: _scale,
            child: Tooltip(
              message: context.tr(
                'New task (hold for quick create)',
                'Tugas baru (tahan untuk aksi cepat)',
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: palette.surface,
                  boxShadow: [
                    BoxShadow(
                      color: palette.shadow,
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(_addButtonRing),
                  child: Material(
                    color: palette.primary,
                    shape: const CircleBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: _handleTap,
                      onLongPress: _openQuickCreateDock,
                      child: SizedBox(
                        width: _addButtonDiameter,
                        height: _addButtonDiameter,
                        child: Icon(
                          Symbols.add,
                          size: 34,
                          weight: 600,
                          color: palette.onPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

enum _QuickCreateChoice { task, habit, focus }

/// Compact quick-action pill dock morphed above the `+` button on long-press
/// (`open-ui 1207517234`: Task · Habit · Focus).
class _QuickCreateDockRoute extends PopupRoute<_QuickCreateChoice> {
  _QuickCreateDockRoute({
    required this.anchorRect,
    required this.reduceMotion,
  });

  final Rect anchorRect;
  final bool reduceMotion;

  @override
  Color? get barrierColor => null;

  @override
  bool get barrierDismissible => true;

  @override
  String? get barrierLabel => 'Quick create';

  @override
  Duration get transitionDuration =>
      reduceMotion ? Duration.zero : const Duration(milliseconds: 210);

  @override
  Duration get reverseTransitionDuration =>
      reduceMotion ? Duration.zero : const Duration(milliseconds: 130);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final Size screenSize = MediaQuery.sizeOf(context);
    final EdgeInsets safe = MediaQuery.paddingOf(context);
    final double bottom = math.max(
      safe.bottom + AppSpacing.lg,
      screenSize.height - anchorRect.top + 10,
    );

    final Animation<double> curved = CurvedAnimation(
      parent: animation,
      curve: const Cubic(0.16, 1, 0.3, 1),
      reverseCurve: Curves.easeInCubic,
    );

    final List<({
      _QuickCreateChoice choice,
      IconData icon,
      String label,
      Color bg,
      Color fg,
    })> items = [
      (
        choice: _QuickCreateChoice.task,
        icon: Symbols.add_task,
        label: context.tr('Task', 'Tugas'),
        bg: palette.primarySoft,
        fg: palette.onPrimarySoft,
      ),
      (
        choice: _QuickCreateChoice.habit,
        icon: Symbols.eco,
        label: context.tr('Habit', 'Kebiasaan'),
        bg: palette.successSoft,
        fg: palette.onSuccessSoft,
      ),
      (
        choice: _QuickCreateChoice.focus,
        icon: Symbols.timer,
        label: context.tr('Focus', 'Fokus'),
        bg: palette.surfaceContainerLow,
        fg: palette.onSurface,
      ),
    ];

    final Widget pill = Material(
      type: MaterialType.transparency,
      child: DecoratedBox(
        key: const Key('quick-create-dock'),
        decoration: BoxDecoration(
          color: palette.surfaceCard,
          borderRadius: BorderRadius.circular(AppRadii.full),
          border: Border.all(color: palette.outlineCard),
          boxShadow: [
            BoxShadow(
              color: palette.shadow,
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(5),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            primary: false,
            physics: const ClampingScrollPhysics(),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (int i = 0; i < items.length; i++) ...[
                  if (i > 0) const SizedBox(width: 4),
                  _QuickCreateDockChip(
                    icon: items[i].icon,
                    label: items[i].label,
                    badgeColor: items[i].bg,
                    fgColor: items[i].fg,
                    textTheme: textTheme,
                    index: i,
                    animation: animation,
                    reduceMotion: reduceMotion,
                    onTap: () => Navigator.of(context).pop(items[i].choice),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () => Navigator.of(context).pop(),
              child: reduceMotion
                  ? ColoredBox(color: palette.scrim.withValues(alpha: 0.35))
                  : FadeTransition(
                      opacity: curved,
                      child: ColoredBox(
                        color: palette.scrim.withValues(alpha: 0.35),
                      ),
                    ),
            ),
          ),
          // The centered `+` button anchors the quick-create dock directly
          // above it, clamped inside the screen at large text scales.
          Positioned(
            left: AppSpacing.lg,
            right: AppSpacing.lg,
            bottom: bottom,
            child: Center(
              child: reduceMotion
                  ? pill
                  : FadeTransition(
                      opacity: curved,
                      child: ScaleTransition(
                        alignment: Alignment.bottomCenter,
                        scale: Tween<double>(begin: 0.86, end: 1).animate(curved),
                        child: pill,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickCreateDockChip extends StatelessWidget {
  const _QuickCreateDockChip({
    required this.icon,
    required this.label,
    required this.badgeColor,
    required this.fgColor,
    required this.textTheme,
    required this.index,
    required this.animation,
    required this.reduceMotion,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color badgeColor;
  final Color fgColor;
  final TextTheme textTheme;
  final int index;
  final Animation<double> animation;
  final bool reduceMotion;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Widget chip = Semantics(
      button: true,
      label: label,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadii.full),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: badgeColor,
              borderRadius: BorderRadius.circular(AppRadii.full),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 17, color: fgColor),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    label,
                    style: textTheme.labelMedium?.copyWith(
                      color: fgColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    if (reduceMotion) {
      return chip;
    }

    final Animation<double> step = CurvedAnimation(
      parent: animation,
      curve: Interval(
        (index * 0.08).clamp(0.0, 0.5),
        (0.55 + index * 0.14).clamp(0.1, 1.0),
        curve: Curves.easeOutCubic,
      ),
    );
    return FadeTransition(
      opacity: step,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.2),
          end: Offset.zero,
        ).animate(step),
        child: chip,
      ),
    );
  }
}
