import 'package:flutter/widgets.dart';

import 'cream_task_logo.dart';

/// Full-screen animated splash for CreamTask.
///
/// Choreography (total ~1400 ms):
/// - 0–350 ms: outer C-arc drawn, inner yellow arc follows 80 ms later.
/// - 350–700 ms: checkmark drawn with a snappy overshoot.
/// - 650–900 ms: accent dot scales in with an elastic bounce.
/// - 800–1150 ms: "CreamTask" wordmark fades in + slides up 12 px.
/// - 1150–1400 ms: hold, then fade out and call [onAnimationComplete].
///
/// When Reduce Motion is active the logo and text are shown statically and
/// [onAnimationComplete] is called after 500 ms.
class CreamTaskSplashScreen extends StatefulWidget {
  const CreamTaskSplashScreen({super.key, this.onAnimationComplete});

  final VoidCallback? onAnimationComplete;

  @override
  State<CreamTaskSplashScreen> createState() => _CreamTaskSplashScreenState();
}

class _CreamTaskSplashScreenState extends State<CreamTaskSplashScreen>
    with SingleTickerProviderStateMixin {
  static const Duration _duration = Duration(milliseconds: 1400);

  late final AnimationController _controller;
  late final Animation<double> _outer;
  late final Animation<double> _inner;
  late final Animation<double> _check;
  late final Animation<double> _dot;
  late final Animation<double> _wordmark;
  late final Animation<double> _exit;

  bool _reduceMotion = false;
  bool _completed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: _duration);

    _outer = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.25, curve: Curves.easeOutCubic),
    );
    _inner = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.057, 0.307, curve: Curves.easeOutCubic),
    );
    _check = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.25, 0.5, curve: Curves.easeOutBack),
    );
    _dot = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.464, 0.643, curve: Curves.elasticOut),
    );
    _wordmark = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.571, 0.821, curve: Curves.easeOutQuart),
    );
    _exit = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.857, 1.0, curve: Curves.easeIn),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      if (MediaQuery.disableAnimationsOf(context)) {
        _reduceMotion = true;
        setState(() {});
        Future<void>.delayed(const Duration(milliseconds: 500), () {
          if (mounted && !_completed) {
            _completed = true;
            widget.onAnimationComplete?.call();
          }
        });
        return;
      }
      _controller.forward().whenComplete(() {
        if (mounted && !_completed) {
          _completed = true;
          widget.onAnimationComplete?.call();
        }
      });
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool dark =
        MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    final Color background =
        dark ? const Color(0xFF1E1E1E) : const Color(0xFFFFFBF0);
    final Color foreground =
        dark ? const Color(0xFFF5F5F5) : const Color(0xFF261A00);
    const Color accent = Color(0xFFFFC107);

    if (_reduceMotion) {
      return AbsorbPointer(
        child: ColoredBox(
          color: background,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                SizedBox(
                  width: 160,
                  height: 160,
                  child: CustomPaint(
                    painter: CreamTaskLogoPainter(
                      foreground: foreground,
                      accent: accent,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'CreamTask',
                  style: TextStyle(
                    fontFamily: 'RedHatDisplay',
                    fontWeight: FontWeight.w700,
                    fontSize: 28,
                    color: foreground,
                    letterSpacing: 0.3,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (BuildContext context, Widget? child) {
        return AbsorbPointer(
          child: Opacity(
            opacity: (1.0 - _exit.value).clamp(0.0, 1.0),
            child: ColoredBox(
              color: background,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    SizedBox(
                      width: 160,
                      height: 160,
                      child: CustomPaint(
                        painter: CreamTaskLogoPainter(
                          foreground: foreground,
                          accent: accent,
                          outerProgress: _outer.value,
                          innerProgress: _inner.value,
                          checkProgress: _check.value,
                          dotScale: _dot.value,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Opacity(
                      opacity: _wordmark.value.clamp(0.0, 1.0),
                      child: Transform.translate(
                        offset: Offset(0, (1.0 - _wordmark.value) * 12),
                        child: Text(
                          'CreamTask',
                          style: TextStyle(
                            fontFamily: 'RedHatDisplay',
                            fontWeight: FontWeight.w700,
                            fontSize: 28,
                            color: foreground,
                            letterSpacing: 0.3,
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
      },
    );
  }
}
