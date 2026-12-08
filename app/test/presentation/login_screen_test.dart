import 'package:flutter_localizations/flutter_localizations.dart'
    hide GlobalMaterialLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import 'package:app/core/theme/app_theme.dart';
import 'package:app/presentation/providers/auth_provider.dart';
import 'package:app/presentation/screens/auth/login_screen.dart';

/// Auth controller that never touches Firebase, so the screen can be pumped
/// offline in a widget test.
class _FakeAuthController extends AuthController {
  @override
  AuthState build() => const AuthState();
}

Widget _wrap(LoginScreen screen, {required String languageCode}) {
  return ProviderScope(
    overrides: [
      authControllerProvider.overrideWith(_FakeAuthController.new),
      firebaseConfiguredProvider.overrideWithValue(false),
    ],
    child: MaterialApp(
      theme: AppTheme.light,
      locale: Locale(languageCode),
      supportedLocales: const <Locale>[Locale('en'), Locale('id')],
      localizationsDelegates: <LocalizationsDelegate<dynamic>>[
        ...GlobalMaterialLocalizations.delegates,
        GlobalWidgetsLocalizations.delegate,
      ],
      home: screen,
    ),
  );
}

void main() {
  testWidgets('login screen shows Indonesian copy by default', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_wrap(const LoginScreen(), languageCode: 'id'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    expect(find.textContaining('Catat tugas dengan kalimat biasa'), findsOneWidget);
    expect(find.text('Masuk'), findsWidgets);
    expect(
      find.text('Tugas tetap tersimpan di perangkat ini.'),
      findsOneWidget,
    );
  });

  testWidgets('login screen shows English copy for locale en', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_wrap(const LoginScreen(), languageCode: 'en'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    expect(find.textContaining('Write tasks in plain words'), findsOneWidget);
    expect(find.text('Sign in'), findsWidgets);
    expect(find.text('Tasks stay on this device.'), findsOneWidget);
  });

  testWidgets('password field toggles visibility', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_wrap(const LoginScreen(), languageCode: 'en'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    expect(find.byIcon(Symbols.visibility), findsOneWidget);

    await tester.tap(find.byIcon(Symbols.visibility));
    await tester.pumpAndSettle();

    expect(find.byIcon(Symbols.visibility_off), findsOneWidget);
  });
}
