import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';

/// Adds an Android ripple above an opaque decorated child without disturbing
/// the child's own size, radius or animation.
///
/// A plain [InkWell] paints under the child, so a filled pill or card would
/// hide the splash. The transparent [Material] in a [Stack] overlay keeps the
/// splash visible on top of the fill.
class TapRipple extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final BorderRadius radius =
        borderRadius ?? BorderRadius.circular(AppRadii.full);
    return Stack(
      // `passthrough` keeps the child's height when the parent has a fixed
      // height (e.g. a pill in a SizedBox), while still letting it shrink-wrap
      // horizontally inside a Wrap.
      fit: StackFit.passthrough,
      children: [
        child,
        Positioned.fill(
          child: Material(
            type: MaterialType.transparency,
            borderRadius: radius,
            clipBehavior: Clip.antiAlias,
            child: InkWell(borderRadius: radius, onTap: onTap),
          ),
        ),
      ],
    );
  }
}
