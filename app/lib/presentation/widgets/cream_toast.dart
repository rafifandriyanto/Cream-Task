import 'dart:async';

import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_language.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';

OverlayEntry? _activeToastEntry;

/// Dismisses any visible [showCreamToast] overlay cleanly.
void hideCreamToast() {
  _activeToastEntry?.remove();
  _activeToastEntry = null;
}

/// Shows a top floating warm-cream pill toast (adapted from OpenUI Cobot
/// `1714813952`) so feedback never collides with [CreamBottomNav].
void showCreamToast(
  BuildContext context, {
  required String message,
  String? actionLabel,
  VoidCallback? onAction,
  bool isError = false,
  Duration duration = const Duration(seconds: 3),
}) {
  final OverlayState? overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) {
    final ScaffoldMessengerState? messenger = ScaffoldMessenger.maybeOf(context);
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          action: actionLabel != null && onAction != null
              ? SnackBarAction(label: actionLabel, onPressed: onAction)
              : null,
        ),
      );
    return;
  }

  hideCreamToast();

  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (BuildContext overlayContext) {
      return _CreamToastOverlay(
        message: message,
        actionLabel: actionLabel,
        onAction: onAction,
        isError: isError,
        duration: duration,
        onRemove: () {
          if (_activeToastEntry == entry) {
            _activeToastEntry = null;
          }
          if (entry.mounted) {
            entry.remove();
          }
        },
      );
    },
  );
  _activeToastEntry = entry;
  overlay.insert(entry);
}

/// Shows the shared completion/reopen toast with an Undo action.
void showTaskCompletionToast(
  BuildContext context, {
  required String title,
  required bool completed,
  required VoidCallback onUndo,
}) {
  showCreamToast(
    context,
    message: completed
        ? context.tr('Completed "$title"', 'Selesai: "$title"')
        : context.tr('Reopened "$title"', 'Dibuka kembali: "$title"'),
    actionLabel: context.tr('Undo', 'Batal'),
    onAction: onUndo,
  );
}

class _CreamToastOverlay extends StatefulWidget {
  const _CreamToastOverlay({
    required this.message,
    required this.isError,
    required this.duration,
    required this.onRemove,
    this.actionLabel,
    this.onAction,
  });

  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool isError;
  final Duration duration;
  final VoidCallback onRemove;

  @override
  State<_CreamToastOverlay> createState() => _CreamToastOverlayState();
}

class _CreamToastOverlayState extends State<_CreamToastOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Timer? _timer;
  bool _dismissing = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
      reverseDuration: const Duration(milliseconds: 140),
    )..forward();
    _timer = Timer(widget.duration, _dismiss);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _dismiss() async {
    if (_dismissing || !mounted) {
      return;
    }
    _dismissing = true;
    _timer?.cancel();
    if (!MediaQuery.disableAnimationsOf(context)) {
      await _controller.reverse();
    }
    if (mounted) {
      widget.onRemove();
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final Color accent = widget.isError ? palette.danger : palette.primary;

    final Animation<double> fade = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
      reverseCurve: Curves.easeIn,
    );
    final Animation<double> scale = Tween<double>(
      begin: 0.88,
      end: 1.0,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutBack,
        reverseCurve: Curves.easeIn,
      ),
    );

    final Widget pill = GestureDetector(
      onVerticalDragEnd: (DragEndDetails details) {
        if ((details.primaryVelocity ?? 0) < -120) {
          _dismiss();
        }
      },
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: widget.isError ? palette.dangerSoft : palette.surfaceCard,
          borderRadius: BorderRadius.circular(AppRadii.full),
          boxShadow: [
            BoxShadow(
              color: palette.shadow,
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          borderRadius: BorderRadius.circular(AppRadii.full),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.sm,
              AppSpacing.sm,
            ),
            child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                widget.isError ? Symbols.error : Symbols.check_circle,
                size: 20,
                fill: 1,
                color: accent,
              ),
              const SizedBox(width: AppSpacing.sm),
              Flexible(
                child: Text(
                  widget.message,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodyMedium?.copyWith(
                    color: palette.onSurface,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              if (widget.actionLabel != null && widget.onAction != null) ...[
                const SizedBox(width: AppSpacing.xs),
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: palette.onPrimarySoft,
                    backgroundColor: palette.primarySoft,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                    ),
                    minimumSize: const Size(48, 36),
                    tapTargetSize: MaterialTapTargetSize.padded,
                    shape: const StadiumBorder(),
                  ),
                  onPressed: () {
                    widget.onAction!();
                    _dismiss();
                  },
                  child: Text(
                    widget.actionLabel!,
                    style: textTheme.labelMedium?.copyWith(
                      color: palette.onPrimarySoft,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ] else
                IconButton(
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  visualDensity: VisualDensity.compact,
                  onPressed: _dismiss,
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

    return Positioned(
      top: MediaQuery.paddingOf(context).top + AppSpacing.sm,
      left: AppSpacing.pageMargin,
      right: AppSpacing.pageMargin,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Semantics(
            liveRegion: true,
            child: reduceMotion
                ? pill
                : FadeTransition(
                    opacity: fade,
                    child: ScaleTransition(scale: scale, child: pill),
                  ),
          ),
        ),
      ),
    );
  }
}
