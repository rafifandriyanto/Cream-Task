import 'dart:developer' as developer;

import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/l10n/app_language.dart';

class AppUser {
  const AppUser({
    required this.uid,
    required this.email,
    this.displayName,
    this.photoURL,
  });

  final String uid;
  final String email;
  final String? displayName;
  final String? photoURL;
}

/// Error yang aman ditampilkan ke pengguna.
class AuthFailure implements Exception {
  const AuthFailure(this.message, {this.isCancelled = false});

  final String message;

  /// True ketika pengguna sendiri membatalkan dialog Google.
  final bool isCancelled;

  @override
  String toString() => 'AuthFailure($message)';
}

/// Satu-satunya pintu masuk ke Firebase Auth + Google Sign-In.
///
/// Repository ini sengaja tidak menyentuh UI. Semua kegagalan diterjemahkan
/// menjadi [AuthFailure] agar layer presentasi tidak perlu tahu detail plugin.
class AuthRepository {
  AuthRepository();

  /// `GoogleSignIn.initialize` wajib dipanggil tepat satu kali.
  Future<void>? _googleSignInInitialization;
  static const String _localUserKey = 'creamtask.local_user';
  static const String _localNameKey = 'creamtask.local_name';
  static const String _localEmailKey = 'creamtask.local_email';
  static const String _localPasswordKey = 'creamtask.local_password_hash';
  static const String _localPhotoKey = 'creamtask.local_photo';
  AppUser? _localUser;

  bool get isFirebaseConfigured => Firebase.apps.isNotEmpty;

  FirebaseAuth get _auth {
    if (!isFirebaseConfigured) {
      throw AuthFailure(_Messages.notConfigured);
    }
    return FirebaseAuth.instance;
  }

  AppUser? get currentUser {
    if (!isFirebaseConfigured) {
      return _localUser;
    }
    final User? user = FirebaseAuth.instance.currentUser;
    return user == null ? _localUser : _fromFirebaseUser(user);
  }

  Stream<AppUser?> get authStateChanges {
    if (!isFirebaseConfigured) {
      return Stream<AppUser?>.value(_localUser);
    }
    return FirebaseAuth.instance.authStateChanges().map(
      (User? user) => user == null ? _localUser : _fromFirebaseUser(user),
    );
  }

  Future<AppUser?> initializeLocalSession() async {
    if (isFirebaseConfigured) {
      final User? user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        return _fromFirebaseUser(user);
      }
    }
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? email = prefs.getString(_localEmailKey);
    if (email == null || email.isEmpty) {
      return null;
    }
    _localUser = AppUser(
      uid: prefs.getString(_localUserKey) ?? 'local-user',
      email: email,
      displayName: prefs.getString(_localNameKey),
      photoURL: prefs.getString(_localPhotoKey),
    );
    return _localUser;
  }

  Future<AppUser> registerWithEmailPassword({
    required String name,
    required String email,
    required String password,
  }) async {
    final String normalizedEmail = email.trim().toLowerCase();
    if (name.trim().isEmpty) {
      throw AuthFailure(
        AppLanguage.tr('Name cannot be empty.', 'Nama tidak boleh kosong.'),
      );
    }
    if (!_validEmail(normalizedEmail)) {
      throw AuthFailure(
        AppLanguage.tr(
          'Enter a valid email address.',
          'Masukkan alamat email yang valid.',
        ),
      );
    }
    if (password.length < 6) {
      throw AuthFailure(
        AppLanguage.tr(
          'Password must be at least 6 characters.',
          'Password minimal 6 karakter.',
        ),
      );
    }
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(_localUserKey, 'local-${normalizedEmail.hashCode}');
    await prefs.setString(_localNameKey, name.trim());
    await prefs.setString(_localEmailKey, normalizedEmail);
    await prefs.setString(_localPasswordKey, _passwordHash(password));
    await prefs.remove(_localPhotoKey);
    _localUser = AppUser(
      uid: 'local-${normalizedEmail.hashCode}',
      email: normalizedEmail,
      displayName: name.trim(),
    );
    return _localUser!;
  }

  Future<AppUser> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    final String normalizedEmail = email.trim().toLowerCase();
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? savedEmail = prefs.getString(_localEmailKey);
    final String? savedHash = prefs.getString(_localPasswordKey);
    if (savedEmail == null ||
        savedHash == null ||
        savedEmail != normalizedEmail ||
        savedHash != _passwordHash(password)) {
      throw AuthFailure(
        AppLanguage.tr(
          'Email or password is incorrect.',
          'Email atau password salah.',
        ),
      );
    }
    _localUser = AppUser(
      uid: prefs.getString(_localUserKey) ?? 'local-user',
      email: savedEmail,
      displayName: prefs.getString(_localNameKey),
      photoURL: prefs.getString(_localPhotoKey),
    );
    return _localUser!;
  }

  /// Membuka dialog Google lalu menukar ID token dengan sesi Firebase.
  Future<AppUser> signInWithGoogle() async {
    final FirebaseAuth auth = _auth;
    try {
      await _ensureGoogleSignInReady();

      final GoogleSignIn googleSignIn = GoogleSignIn.instance;
      if (!googleSignIn.supportsAuthenticate()) {
        throw AuthFailure(_Messages.unsupportedPlatform);
      }

      final GoogleSignInAccount account = await googleSignIn.authenticate();
      final String? idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw AuthFailure(_Messages.missingIdToken);
      }

      final OAuthCredential credential = GoogleAuthProvider.credential(
        idToken: idToken,
      );
      final UserCredential result = await auth.signInWithCredential(credential);
      final User? user = result.user;
      if (user == null) {
        throw AuthFailure(_Messages.unknown);
      }
      return _fromFirebaseUser(user);
    } on AuthFailure {
      rethrow;
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) {
        throw AuthFailure(_Messages.cancelled, isCancelled: true);
      }
      throw AuthFailure(
        _Messages.googleFailed(error.description ?? error.code.name),
      );
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_firebaseMessage(error));
    } catch (error) {
      developer.log(
        'Google sign-in failed',
        name: 'AuthRepository',
        error: error,
      );
      throw AuthFailure(_Messages.unknown);
    }
  }

  Future<void> signOut() async {
    if (!isFirebaseConfigured) {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.remove(_localUserKey);
      await prefs.remove(_localNameKey);
      await prefs.remove(_localEmailKey);
      await prefs.remove(_localPasswordKey);
      await prefs.remove(_localPhotoKey);
      _localUser = null;
      return;
    }
    try {
      if (_googleSignInInitialization != null) {
        await _googleSignInInitialization;
        await GoogleSignIn.instance.signOut();
      }
    } catch (error) {
      // Google sign-out bersifat best-effort; Firebase tetap sumber kebenaran.
      developer.log(
        'Google sign-out failed',
        name: 'AuthRepository',
        error: error,
      );
    }
    await FirebaseAuth.instance.signOut();
  }

  Future<AppUser> updateDisplayName(String displayName) async {
    if (!isFirebaseConfigured) {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString(_localNameKey, displayName.trim());
      _localUser = AppUser(
        uid: _localUser?.uid ?? 'local-user',
        email: _localUser?.email ?? '',
        displayName: displayName.trim(),
        photoURL: _localUser?.photoURL,
      );
      return _localUser!;
    }
    final FirebaseAuth auth = _auth;
    final User? user = auth.currentUser;
    if (user == null) {
      throw AuthFailure(_Messages.noUser);
    }
    try {
      await user.updateDisplayName(displayName);
      await user.reload();
      final User? refreshed = auth.currentUser;
      if (refreshed == null) {
        throw AuthFailure(_Messages.noUser);
      }
      return _fromFirebaseUser(refreshed);
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_firebaseMessage(error));
    }
  }

  /// Menyimpan path foto lokal ke profil Firebase.
  ///
  /// Firebase Storage belum termasuk dependency Phase 1, jadi foto disimpan
  /// sebagai URI `file://` di `photoURL`. Saat Storage ditambahkan, method ini
  /// bisa diganti menjadi upload lalu menyimpan URL HTTPS.
  Future<AppUser> updatePhoto(String localFilePath) async {
    if (!isFirebaseConfigured) {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString(_localPhotoKey, Uri.file(localFilePath).toString());
      _localUser = AppUser(
        uid: _localUser?.uid ?? 'local-user',
        email: _localUser?.email ?? '',
        displayName: _localUser?.displayName,
        photoURL: Uri.file(localFilePath).toString(),
      );
      return _localUser!;
    }
    final FirebaseAuth auth = _auth;
    final User? user = auth.currentUser;
    if (user == null) {
      throw AuthFailure(_Messages.noUser);
    }
    try {
      await user.updatePhotoURL(Uri.file(localFilePath).toString());
      await user.reload();
      final User? refreshed = auth.currentUser;
      if (refreshed == null) {
        throw AuthFailure(_Messages.noUser);
      }
      return _fromFirebaseUser(refreshed);
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_firebaseMessage(error));
    }
  }

  AppUser _fromFirebaseUser(User user) {
    return AppUser(
      uid: user.uid,
      email: user.email ?? '',
      displayName: user.displayName,
      photoURL: user.photoURL,
    );
  }

  String _passwordHash(String password) {
    return sha256.convert(utf8.encode(password)).toString();
  }

  bool _validEmail(String email) {
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email);
  }

  Future<void> _ensureGoogleSignInReady() {
    return _googleSignInInitialization ??= GoogleSignIn.instance.initialize();
  }

  String _firebaseMessage(FirebaseAuthException error) {
    switch (error.code) {
      case 'network-request-failed':
        return _Messages.network;
      case 'account-exists-with-different-credential':
        return _Messages.accountConflict;
      case 'operation-not-allowed':
        return _Messages.providerDisabled;
      default:
        return _Messages.firebaseFailed(error.message ?? error.code);
    }
  }
}

abstract final class _Messages {
  const _Messages._();

  static String get notConfigured => AppLanguage.tr(
    'Firebase is not configured. Add google-services.json (Android) or '
        'GoogleService-Info.plist (iOS), then restart.',
    'Firebase belum dikonfigurasi. Tambahkan google-services.json '
        '(Android) atau GoogleService-Info.plist (iOS), lalu jalankan ulang.',
  );
  static String get unsupportedPlatform => AppLanguage.tr(
    'Google Sign-In is not supported on this platform.',
    'Google Sign-In tidak didukung pada platform ini.',
  );
  static String get missingIdToken => AppLanguage.tr(
    'Google did not return an ID token. Make sure google-services.json '
        'includes the web OAuth client (client_type: 3).',
    'Google tidak mengembalikan ID token. Pastikan google-services.json '
        'memuat OAuth client web (client_type: 3).',
  );
  static String get cancelled =>
      AppLanguage.tr('Sign-in cancelled.', 'Login dibatalkan.');
  static String get unknown => AppLanguage.tr(
    'Something went wrong while signing in. Please try again.',
    'Terjadi kesalahan saat login. Silakan coba lagi.',
  );
  static String get noUser => AppLanguage.tr(
    'Your session was not found. Please sign in again.',
    'Sesi login tidak ditemukan. Silakan masuk kembali.',
  );
  static String get network => AppLanguage.tr(
    'No internet connection. Check your network and try again.',
    'Tidak ada koneksi internet. Periksa jaringan lalu coba lagi.',
  );
  static String get accountConflict => AppLanguage.tr(
    'This email is already registered with a different sign-in method.',
    'Email ini sudah terdaftar dengan metode login lain.',
  );
  static String get providerDisabled => AppLanguage.tr(
    'Google Sign-In is not enabled in the Firebase Console.',
    'Google Sign-In belum diaktifkan di Firebase Console.',
  );

  static String googleFailed(String detail) => AppLanguage.tr(
    'Google Sign-In failed: $detail',
    'Google Sign-In gagal: $detail',
  );

  static String firebaseFailed(String detail) => AppLanguage.tr(
    'Firebase Auth failed: $detail',
    'Firebase Auth gagal: $detail',
  );
}
