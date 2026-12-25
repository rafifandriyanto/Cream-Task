import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';

/// Single option for [SlidingSegmentedControl].
class SlidingSegment<T> {
  const SlidingSegment({required this.value, required this.label});

  final T value;
  final String label;
}

/// Capsule segmented control whose active warm-cream indicator glides between
/// tabs on a damped spring (`open-ui 1551272824`), reversing mid-flight cleanly
/// and snapping without overshoot when system Reduced Motion is active.
class SlidingSegmentedControl<T> extends StatefulWidget {
  const SlidingSegmentedControl({
    super.key,
    required this.segments,
    required this.value,
    required this.onChanged,
    this.expand = true,
    this.minSegmentWidth = 72,
  }) : assert(segments.length >= 2, 'At least two segments are required.');

  final List<SlidingSegment<T>> segments;
  final T value;
  final ValueChanged<T> onChanged;
  final bool expand;
  final double minSegmentWidth;

  @override
  State<SlidingSegmentedControl<T>> createState() =>
      _SlidingSegmentedControlState<T>();
}

class _SlidingSegmentedControlState<T> extends State<SlidingSegmentedControl<T>>
    with SingleTickerProviderStateMixin {
  static final SpringDescription _spring = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 460,
    ratio: 0.92,
  );
  static const Tolerance _springTolerance = Tolerance(
    distance: 0.002,
    velocity: 0.01,
  );

  late final AnimationController _controller = AnimationController.unbounded(
    vsync: this,
    value: _selectedIndex.toDouble(),
  );

  int get _selectedIndex {
    final int idx = widget.segments.indexWhere(
      (SlidingSegment<T> s) => s.value == widget.value,
    );
    return idx < 0 ? 0 : idx;
  }

  @override
  void didUpdateWidget(covariant SlidingSegmentedControl<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    final double target = _selectedIndex.toDouble();
    if ((target - _controller.value).abs() < 0.001 && !_controller.isAnimating) {
      return;
    }
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = target;
      return;
    }
    _controller.animateWith(
      SpringSimulation(
        _spring,
        _controller.value,
        target,
        _controller.velocity,
        tolerance: _springTolerance,
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final int count = widget.segments.length;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion) {
      final double target = _selectedIndex.toDouble();
      if (_controller.value != target) {
        _controller.value = target;
      }
    }

    final Widget track = DecoratedBox(
      decoration: BoxDecoration(
        color: palette.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppRadii.full),
        border: Border.all(color: palette.outlineSubtle),
      ),
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadii.full),
          child: Stack(
            children: [
              Positioned.fill(
                child: RepaintBoundary(
                  child: AnimatedBuilder(
                    animation: _controller,
                    builder: (BuildContext context, Widget? child) {
                      final double pos = _controller.value.clamp(
                        0.0,
                        (count - 1).toDouble(),
                      );
                      final double alignX = -1.0 + 2.0 * (pos / (count - 1));
                      return Align(
                        alignment: Alignment(alignX, 0),
                        child: FractionallySizedBox(
                          widthFactor: 1 / count,
                          heightFactor: 1,
                          child: child,
                        ),
                      );
                    },
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: palette.primarySoft,
                        borderRadius: BorderRadius.circular(AppRadii.full),
                      ),
                    ),
                  ),
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.max,
                children: [
                  for (final SlidingSegment<T> segment in widget.segments)
                    Expanded(
                      child: _SegmentButton(
                        label: segment.label,
                        selected: segment.value == widget.value,
                        minWidth: widget.minSegmentWidth,
                        textTheme: textTheme,
                        palette: palette,
                        onTap: () => widget.onChanged(segment.value),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (widget.expand) {
      return track;
    }
    return IntrinsicWidth(child: track);
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
    required this.label,
    required this.selected,
    required this.minWidth,
    required this.textTheme,
    required this.palette,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final double minWidth;
  final TextTheme textTheme;
  final AppPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadii.full),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: minWidth, minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: Center(
                child: AnimatedDefaultTextStyle(
                  duration: AppDurations.resolve(
                    context,
                    AppDurations.stateChange,
                  ),
                  curve: AppDurations.stateCurve,
                  style: (textTheme.labelMedium ?? const TextStyle()).copyWith(
                    color: selected
                        ? palette.onPrimarySoft
                        : palette.onSurfaceVariant,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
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
