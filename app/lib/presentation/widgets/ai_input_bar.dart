import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_language.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';

/// Natural-language capture bar used on Home.
///
/// Features a subtle warm amber focus/thinking pulse adapted from OpenUI
/// Google Gemini `1636643394` while keeping contrast high and motion restrained.
class AiInputBar extends StatefulWidget {
  const AiInputBar({
    super.key,
    required this.onSubmit,
    this.hint,
    this.isLoading = false,
  });

  final ValueChanged<String> onSubmit;
  final String? hint;
  final bool isLoading;

  @override
  State<AiInputBar> createState() => _AiInputBarState();
}

class _AiInputBarState extends State<AiInputBar>
    with SingleTickerProviderStateMixin {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncPulse();
  }

  @override
  void didUpdateWidget(covariant AiInputBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isLoading != widget.isLoading) {
      _syncPulse();
    }
  }

  @override
  void dispose() {
    _focusNode
      ..removeListener(_onFocusChanged)
      ..dispose();
    _pulse.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _onFocusChanged() {
    if (_focused == _focusNode.hasFocus) {
      return;
    }
    setState(() => _focused = _focusNode.hasFocus);
    _syncPulse();
  }

  void _syncPulse() {
    final bool active = _focused || widget.isLoading;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (active && !reduceMotion) {
      if (!_pulse.isAnimating) {
        _pulse.repeat(reverse: true);
      }
    } else if (_pulse.isAnimating || _pulse.value != 0) {
      _pulse.stop();
      _pulse.value = 0;
    }
  }

  void _submit() {
    if (widget.isLoading) {
      return;
    }
    final String value = _controller.text.trim();
    if (value.isEmpty) {
      return;
    }
    widget.onSubmit(value);
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final bool active = _focused || widget.isLoading;

    return AnimatedBuilder(
      animation: _pulse,
      builder: (BuildContext context, Widget? child) {
        final double t = _pulse.value;
        final Color borderColor = active
            ? Color.lerp(
                palette.primarySoft,
                palette.primary,
                0.45 + 0.55 * t,
              )!
            : palette.outlineCard;
        final double shadowAlpha = active ? (0.12 + 0.12 * t) : 0.0;

        return Container(
          decoration: BoxDecoration(
            color: palette.surfaceCard,
            borderRadius: BorderRadius.circular(AppRadii.full),
            border: Border.all(color: borderColor, width: active ? 1.5 : 1),
            boxShadow: shadowAlpha > 0
                ? <BoxShadow>[
                    BoxShadow(
                      color: palette.primary.withValues(alpha: shadowAlpha),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.xs,
            AppSpacing.xs,
            AppSpacing.xs,
          ),
          child: child,
        );
      },
      child: Row(
        children: [
          AnimatedRotation(
            turns: widget.isLoading ? 0.5 : 0,
            duration: AppDurations.resolve(
              context,
              const Duration(milliseconds: 500),
            ),
            child: Icon(
              Symbols.auto_awesome,
              size: 20,
              color: palette.primary,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: TextField(
              controller: _controller,
              focusNode: _focusNode,
              enabled: !widget.isLoading,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
              style: textTheme.bodyMedium?.copyWith(color: palette.onSurface),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                contentPadding: const EdgeInsets.symmetric(
                  vertical: AppSpacing.sm,
                ),
                hint: Text(
                  widget.hint ??
                      context.tr(
                        "Try 'Buy groceries tomorrow at 5 PM'",
                        "Coba 'Beli susu besok jam 5 sore'",
                      ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: palette.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ),
          Semantics(
            button: true,
            label: context.tr(
              'Submit task description',
              'Kirim deskripsi tugas',
            ),
            child: Material(
              color: palette.primary,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: widget.isLoading ? null : _submit,
                child: SizedBox(
                  width: 48,
                  height: 48,
                  child: Center(
                    child: widget.isLoading
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: palette.onPrimary,
                            ),
                          )
                        : Icon(
                            Symbols.arrow_upward,
                            size: 20,
                            color: palette.onPrimary,
                          ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
