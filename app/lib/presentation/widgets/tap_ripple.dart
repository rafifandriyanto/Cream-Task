import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';

/// Adds an Android ripple and subtle GPU press scale above an opaque decorated
/// child without disturbing the child's own layout size or radius.
///
/// A plain [InkWell] paints under the child, so a filled pill or card would
/// hide the splash. The transparent [Material] in a [Stack] overlay keeps the
/// splash visible on top of the fill.
class TapRipple extends StatefulWidget {
  const TapRipple({
    super.key,
    required this.onTap,
    required this.child,
    this.borderRadius,
  });

  final VoidCallback onTap;
  final Widget child;
  final BorderRadius? borderRadius;

  @override
  State<TapRipple> createState() => _TapRippleState();
}

class _TapRippleState extends State<TapRipple> {
  bool _pressed = false;

  void _setPressed(bool next) {
    if (_pressed == next || !mounted) {
      return;
    }
    setState(() => _pressed = next);
  }

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius =
        widget.borderRadius ?? BorderRadius.circular(AppRadii.full);
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    return AnimatedScale(
      scale: !reduceMotion && _pressed ? 0.97 : 1.0,
      duration: AppDurations.resolve(
        context,
        const Duration(milliseconds: 95),
      ),
      curve: Curves.easeOutCubic,
      child: Stack(
        // `passthrough` keeps the child's height when the parent has a fixed
        // height (e.g. a pill in a SizedBox), while still letting it shrink-wrap
        // horizontally inside a Wrap.
        fit: StackFit.passthrough,
        children: [
          widget.child,
          Positioned.fill(
            child: Material(
              type: MaterialType.transparency,
              borderRadius: radius,
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                borderRadius: radius,
                onTapDown: (_) => _setPressed(true),
                onTapUp: (_) => _setPressed(false),
                onTapCancel: () => _setPressed(false),
                onTap: widget.onTap,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
