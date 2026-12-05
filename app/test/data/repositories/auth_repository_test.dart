import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:app/data/repositories/auth_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('registers and restores a local email account', () async {
    final AuthRepository repository = AuthRepository();

    final AppUser registered = await repository.registerWithEmailPassword(
      name: 'Sadia Rahman',
      email: 'sadia@example.com',
      password: 'cream123',
    );

    expect(registered.displayName, 'Sadia Rahman');
    expect(registered.email, 'sadia@example.com');

    final AppUser? restored =
        await repository.initializeLocalSession();
    expect(restored?.email, 'sadia@example.com');

    final AuthRepository newSession = AuthRepository();
    final AppUser? loaded = await newSession.initializeLocalSession();
    expect(loaded?.displayName, 'Sadia Rahman');
  });

  test('rejects invalid email and short password', () async {
    final AuthRepository repository = AuthRepository();

    await expectLater(
      repository.registerWithEmailPassword(
        name: 'Sadia',
        email: 'not-an-email',
        password: '123456',
      ),
      throwsA(isA<AuthFailure>()),
    );

    await expectLater(
      repository.registerWithEmailPassword(
        name: 'Sadia',
        email: 'sadia@example.com',
        password: '123',
      ),
      throwsA(isA<AuthFailure>()),
    );
  });

  test('sign in rejects wrong password', () async {
    final AuthRepository repository = AuthRepository();
    await repository.registerWithEmailPassword(
      name: 'Sadia',
      email: 'sadia@example.com',
      password: 'cream123',
    );

    await expectLater(
      repository.signInWithEmailPassword(
        email: 'sadia@example.com',
        password: 'wrong-password',
      ),
      throwsA(isA<AuthFailure>()),
    );
  });
}
