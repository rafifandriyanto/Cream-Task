import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_language.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';

/// Natural-language capture bar used on Home.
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

class _AiInputBarState extends State<AiInputBar> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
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

    return Container(
      decoration: BoxDecoration(
        color: palette.surfaceCard,
        borderRadius: BorderRadius.circular(AppRadii.full),
        border: Border.all(color: palette.outlineCard),
      ),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xs,
        AppSpacing.xs,
        AppSpacing.xs,
      ),
      child: Row(
        children: [
          Icon(Symbols.auto_awesome, size: 20, color: palette.primary),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: TextField(
              controller: _controller,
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
