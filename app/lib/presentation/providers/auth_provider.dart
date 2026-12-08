import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_language.dart';
import '../../data/repositories/auth_repository.dart';
export '../../data/repositories/auth_repository.dart' show AppUser;

/// Snapshot state autentikasi yang dibaca UI.
class AuthState {
  const AuthState({this.user, this.isLoading = false, this.errorMessage});

  final AppUser? user;
  final bool isLoading;
  final String? errorMessage;

  bool get isSignedIn => user != null;

  AuthState copyWith({
    AppUser? user,
    bool clearUser = false,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AuthState(
      user: clearUser ? null : (user ?? this.user),
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

final Provider<AuthRepository> authRepositoryProvider =
    Provider<AuthRepository>((ref) => AuthRepository());

/// True bila Firebase sudah diinisialisasi (config file tersedia).
final Provider<bool> firebaseConfiguredProvider = Provider<bool>((ref) {
  return ref.watch(authRepositoryProvider).isFirebaseConfigured;
});

final NotifierProvider<AuthController, AuthState> authControllerProvider =
    NotifierProvider<AuthController, AuthState>(AuthController.new);

class AuthController extends Notifier<AuthState> {
  late final AuthRepository _repository;
  StreamSubscription<AppUser?>? _subscription;

  @override
  AuthState build() {
    _repository = ref.watch(authRepositoryProvider);
    _subscription = _repository.authStateChanges.listen(
      (AppUser? user) => state = AuthState(user: user),
      onError: (Object error) {
        state = AuthState(errorMessage: _messageFor(error));
      },
    );
    ref.onDispose(() {
      _subscription?.cancel();
    });
    unawaited(
      _repository.initializeLocalSession().then((AppUser? user) {
        state = AuthState(user: user);
      }),
    );
    return AuthState(user: _repository.currentUser);
  }

  Future<void> registerWithEmailPassword({
    required String name,
    required String email,
    required String password,
  }) async {
    if (state.isLoading) {
      return;
    }
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final AppUser user = await _repository.registerWithEmailPassword(
        name: name,
        email: email,
        password: password,
      );
      state = AuthState(user: user);
    } on AuthFailure catch (failure) {
      state = AuthState(errorMessage: failure.message);
    }
  }

  Future<void> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    if (state.isLoading) {
      return;
    }
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final AppUser user = await _repository.signInWithEmailPassword(
        email: email,
        password: password,
      );
      state = AuthState(user: user);
    } on AuthFailure catch (failure) {
      state = AuthState(errorMessage: failure.message);
    }
  }

  Future<void> signInWithGoogle() async {
    if (state.isLoading) {
      return;
    }
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final AppUser user = await _repository.signInWithGoogle();
      state = AuthState(user: user);
    } on AuthFailure catch (failure) {
      state = AuthState(
        user: _repository.currentUser,
        errorMessage: failure.isCancelled ? null : failure.message,
      );
    } catch (error) {
      state = AuthState(
        user: _repository.currentUser,
        errorMessage: _messageFor(error),
      );
    }
  }

  Future<void> signOut() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await _repository.signOut();
      state = const AuthState();
    } on AuthFailure catch (failure) {
      state = AuthState(
        user: _repository.currentUser,
        errorMessage: failure.message,
      );
    } catch (error) {
      state = AuthState(
        user: _repository.currentUser,
        errorMessage: _messageFor(error),
      );
    }
  }

  Future<bool> updateDisplayName(String displayName) async {
    final String value = displayName.trim();
    if (value.isEmpty) {
      state = state.copyWith(errorMessage: _Messages.emptyName);
      return false;
    }
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final AppUser user = await _repository.updateDisplayName(value);
      state = AuthState(user: user);
      return true;
    } on AuthFailure catch (failure) {
      state = AuthState(
        user: _repository.currentUser,
        errorMessage: failure.message,
      );
      return false;
    } catch (error) {
      state = AuthState(
        user: _repository.currentUser,
        errorMessage: _messageFor(error),
      );
      return false;
    }
  }

  Future<bool> updatePhoto(String localFilePath) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final AppUser user = await _repository.updatePhoto(localFilePath);
      state = AuthState(user: user);
      return true;
    } on AuthFailure catch (failure) {
      state = AuthState(
        user: _repository.currentUser,
        errorMessage: failure.message,
      );
      return false;
    } catch (error) {
      state = AuthState(
        user: _repository.currentUser,
        errorMessage: _messageFor(error),
      );
      return false;
    }
  }

  void clearError() {
    state = state.copyWith(clearError: true);
  }

  String _messageFor(Object error) {
    if (error is AuthFailure) {
      return error.message;
    }
    if (error is FirebaseAuthException) {
      return error.message ?? _Messages.unknown;
    }
    return _Messages.unknown;
  }
}

abstract final class _Messages {
  const _Messages._();

  static String get emptyName =>
      AppLanguage.tr('Name cannot be empty.', 'Nama tidak boleh kosong.');
  static String get unknown => AppLanguage.tr(
    'Something went wrong. Please try again.',
    'Terjadi kesalahan. Silakan coba lagi.',
  );
}
