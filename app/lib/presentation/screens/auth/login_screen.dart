import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_language.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/cream_task_logo.dart';

/// Layar masuk pertama CreamTask.
///
/// Memakai cream `#FFFBF0` sebagai surface dan tombol utama berwarna
/// `#FFC107` (AppColors.primary) sesuai DESIGN.md.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isLogin = true;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final AuthController controller =
        ref.read(authControllerProvider.notifier);
    if (_isLogin) {
      await controller.signInWithEmailPassword(
        email: _emailController.text,
        password: _passwordController.text,
      );
    } else {
      await controller.registerWithEmailPassword(
        name: _nameController.text,
        email: _emailController.text,
        password: _passwordController.text,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final WidgetRef ref = this.ref;
    final AppPalette palette = context.palette;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final AuthState auth = ref.watch(authControllerProvider);
    final bool firebaseConfigured = ref.watch(firebaseConfiguredProvider);
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Scaffold(
      backgroundColor: palette.surface,
      body: SafeArea(
        child: Stack(
          children: <Widget>[
            // Soft, warm editorial shapes in the background.
            Positioned(
              top: -48,
              right: -64,
              child: _SoftBlob(diameter: 200, color: palette.primarySoft),
            ),
            Positioned(
              bottom: -96,
              left: -48,
              child: _SoftBlob(diameter: 240, color: palette.primarySoft),
            ),
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.pageMargin,
                  vertical: AppSpacing.section,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      _Entrance(
                        delay: Duration.zero,
                        reduceMotion: reduceMotion,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: palette.primarySoft,
                                borderRadius: AppRadii.mdAll,
                                border: Border.all(color: palette.outlineCard),
                              ),
                              child: CustomPaint(
                                painter: CreamTaskLogoPainter(
                                  foreground: palette.onPrimarySoft,
                                  accent: palette.primary,
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Text(
                              _Strings.appName,
                              style: textTheme.titleLarge?.copyWith(
                                color: palette.onSurface,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.section),
                      _Entrance(
                        delay: const Duration(milliseconds: 80),
                        reduceMotion: reduceMotion,
                        child: Column(
                          children: <Widget>[
                            Text(
                              context.tr(
                                'Your day,\nlighter.',
                                'Hari kamu,\nlebih ringan.',
                              ),
                              textAlign: TextAlign.center,
                              style: textTheme.headlineLarge?.copyWith(
                                color: palette.onSurface,
                                height: 1.1,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Container(
                              width: 48,
                              height: 3,
                              decoration: BoxDecoration(
                                color: palette.primary,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              context.tr(
                                "Write tasks in plain words. We'll tidy the rest.",
                                'Catat tugas dengan kalimat biasa. Sisanya kami rapikan.',
                              ),
                              textAlign: TextAlign.center,
                              style: textTheme.bodyMedium?.copyWith(
                                color: palette.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.section),
                      _Entrance(
                        delay: const Duration(milliseconds: 160),
                        reduceMotion: reduceMotion,
                        child: Container(
                          padding: const EdgeInsets.all(AppSpacing.xl),
                          decoration: BoxDecoration(
                            color: palette.surfaceCard,
                            borderRadius: AppRadii.xlAll,
                            border: Border.all(color: palette.outlineCard),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              Text(
                                _isLogin
                                    ? context.tr('Sign in', 'Masuk')
                                    : context.tr('Create account', 'Buat akun'),
                                style: textTheme.headlineSmall?.copyWith(
                                  color: palette.onSurface,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                _isLogin
                                    ? context.tr(
                                        'Sign in to keep your profile and preferences together.',
                                        'Masuk supaya profil dan pengaturan tetap tersimpan.',
                                      )
                                    : context.tr(
                                        'One account for your profile and preferences.',
                                        'Satu akun untuk profil dan pengaturanmu.',
                                      ),
                                style: textTheme.bodySmall?.copyWith(
                                  color: palette.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xl),
                              if (!_isLogin) ...<Widget>[
                                TextField(
                                  controller: _nameController,
                                  textInputAction: TextInputAction.next,
                                  decoration: InputDecoration(
                                    labelText: context.tr('Name', 'Nama'),
                                    hintText: context.tr(
                                      'Your name',
                                      'Nama kamu',
                                    ),
                                    prefixIcon: const Icon(Symbols.person),
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.md),
                              ],
                              TextField(
                                controller: _emailController,
                                keyboardType: TextInputType.emailAddress,
                                autofillHints: const <String>[
                                  AutofillHints.email,
                                ],
                                textInputAction: TextInputAction.next,
                                decoration: InputDecoration(
                                  labelText: 'Email',
                                  hintText: 'name@example.com',
                                  prefixIcon: const Icon(Symbols.mail),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.md),
                              TextField(
                                controller: _passwordController,
                                obscureText: _obscurePassword,
                                autofillHints: const <String>[
                                  AutofillHints.password,
                                ],
                                textInputAction: TextInputAction.done,
                                onSubmitted: (_) => _submit(),
                                decoration: InputDecoration(
                                  labelText: context.tr(
                                    'Password',
                                    'Kata sandi',
                                  ),
                                  hintText: context.tr(
                                    'Minimum 6 characters',
                                    'Minimal 6 karakter',
                                  ),
                                  prefixIcon: const Icon(Symbols.lock),
                                  suffixIcon: IconButton(
                                    onPressed: () => setState(
                                      () => _obscurePassword =
                                          !_obscurePassword,
                                    ),
                                    icon: Icon(
                                      _obscurePassword
                                          ? Symbols.visibility
                                          : Symbols.visibility_off,
                                      size: 20,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.lg),
                              FilledButton(
                                onPressed: auth.isLoading ? null : _submit,
                                child: auth.isLoading
                                    ? Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: <Widget>[
                                          SizedBox(
                                            width: 16,
                                            height: 16,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: palette.onPrimary,
                                            ),
                                          ),
                                          const SizedBox(width: AppSpacing.sm),
                                          Text(
                                            context.tr(
                                              'Processing...',
                                              'Memproses...',
                                            ),
                                          ),
                                        ],
                                      )
                                    : Text(
                                        _isLogin
                                            ? context.tr('Sign in', 'Masuk')
                                            : context.tr(
                                                'Create account',
                                                'Buat akun',
                                              ),
                                      ),
                              ),
                              TextButton(
                                onPressed: auth.isLoading
                                    ? null
                                    : () => setState(() => _isLogin = !_isLogin),
                                child: Text(
                                  _isLogin
                                      ? context.tr(
                                          'No account yet? Sign up',
                                          'Belum punya akun? Daftar',
                                        )
                                      : context.tr(
                                          'Already have an account? Sign in',
                                          'Sudah punya akun? Masuk',
                                        ),
                                ),
                              ),
                              if (firebaseConfigured) ...<Widget>[
                                const SizedBox(height: AppSpacing.sm),
                                OutlinedButton.icon(
                                  onPressed: auth.isLoading
                                      ? null
                                      : () => ref
                                            .read(
                                              authControllerProvider.notifier,
                                            )
                                            .signInWithGoogle(),
                                  icon: Image.asset(
                                    'assets/images/google_g.png',
                                    width: 20,
                                    height: 20,
                                    filterQuality: FilterQuality.high,
                                  ),
                                  label: Text(
                                    context.tr(
                                      'Continue with Google',
                                      'Lanjut dengan Google',
                                    ),
                                  ),
                                ),
                              ],
                              if (auth.errorMessage != null) ...<Widget>[
                                const SizedBox(height: AppSpacing.md),
                                _Notice(
                                  icon: Symbols.error,
                                  message: auth.errorMessage!,
                                  background: palette.dangerSoft,
                                  foreground: palette.onDangerSoft,
                                  border: palette.danger,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.section),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          Icon(
                            Symbols.lock,
                            size: 14,
                            color: palette.onSurfaceVariant,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Flexible(
                            child: Text(
                              context.tr(
                                'Tasks stay on this device.',
                                'Tugas tetap tersimpan di perangkat ini.',
                              ),
                              textAlign: TextAlign.center,
                              style: textTheme.labelSmall?.copyWith(
                                color: palette.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (MediaQuery.sizeOf(context).height >= 700) ...<Widget>[
                        const SizedBox(height: AppSpacing.section),
                        const IgnorePointer(child: _MiniTaskCard()),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Decorative, non-interactive task card shown only on tall screens.
class _MiniTaskCard extends StatelessWidget {
  const _MiniTaskCard();

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: palette.surfaceCard,
        borderRadius: AppRadii.lgAll,
        border: Border.all(color: palette.outlineCard),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: palette.primarySoft,
              shape: BoxShape.circle,
              border: Border.all(color: palette.outlineCard),
            ),
            child: Icon(
              Symbols.check,
              size: 14,
              color: palette.onPrimarySoft,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  height: 8,
                  width: 148,
                  decoration: BoxDecoration(
                    color: palette.onSurface.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  height: 6,
                  width: 92,
                  decoration: BoxDecoration(
                    color: palette.onSurface.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: palette.primarySoft,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Container(
              height: 6,
              width: 28,
              decoration: BoxDecoration(
                color: palette.onPrimarySoft.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A single soft, out-of-focus circle used for the warm editorial backdrop.
class _SoftBlob extends StatelessWidget {
  const _SoftBlob({required this.diameter, required this.color});

  final double diameter;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: diameter,
      height: diameter,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.45),
      ),
    );
  }
}

/// Fades and slides its child up 12px on first build.
///
/// Collapses to the final state when the user has animations disabled.
class _Entrance extends StatefulWidget {
  const _Entrance({
    required this.child,
    required this.delay,
    required this.reduceMotion,
  });

  final Widget child;
  final Duration delay;
  final bool reduceMotion;

  @override
  State<_Entrance> createState() => _EntranceState();
}

class _EntranceState extends State<_Entrance> {
  static const Duration _duration = Duration(milliseconds: 260);
  bool _visible = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (widget.reduceMotion) {
      _visible = true;
      return;
    }
    if (widget.delay == Duration.zero) {
      _visible = true;
    } else {
      _timer = Timer(widget.delay, () {
        if (mounted) {
          setState(() => _visible = true);
        }
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: _visible ? 1 : 0,
      duration: widget.reduceMotion ? Duration.zero : _duration,
      curve: Curves.easeOutCubic,
      child: AnimatedSlide(
        offset: _visible ? Offset.zero : const Offset(0, 0.04),
        duration: widget.reduceMotion ? Duration.zero : _duration,
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({
    required this.icon,
    required this.message,
    required this.background,
    required this.foreground,
    required this.border,
  });

  final IconData icon;
  final String message;
  final Color background;
  final Color foreground;
  final Color border;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: background,
        borderRadius: AppRadii.mdAll,
        border: Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 18, color: foreground),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: foreground,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

abstract final class _Strings {
  const _Strings._();

  static const String appName = 'CreamTask';
}
