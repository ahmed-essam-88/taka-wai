import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:firebase_core/firebase_core.dart';
import '../domain/auth_service.dart';

/// Firebase Authentication (email + password, free Spark plan).
/// Configuration comes from --dart-define values so no keys live in source:
/// FB_API_KEY, FB_APP_ID, FB_PROJECT_ID, FB_SENDER_ID.
class FirebaseAuthService implements AuthService {
  FirebaseAuthService._();

  static Future<AuthService> create() async {
    const key = String.fromEnvironment('FB_API_KEY');
    const appId = String.fromEnvironment('FB_APP_ID');
    const project = String.fromEnvironment('FB_PROJECT_ID');
    const sender = String.fromEnvironment('FB_SENDER_ID');
    if (key.isEmpty || appId.isEmpty || project.isEmpty) {
      return UnavailableAuthService();
    }
    try {
      await Firebase.initializeApp(
        options: const FirebaseOptions(
          apiKey: key,
          appId: appId,
          projectId: project,
          messagingSenderId: sender,
        ),
      ).timeout(const Duration(seconds: 8));
      return FirebaseAuthService._();
    } catch (_) {
      return UnavailableAuthService();
    }
  }

  fb.FirebaseAuth get _a => fb.FirebaseAuth.instance;

  AuthUser? _map(fb.User? u) =>
      u == null ? null : AuthUser(u.uid, u.email ?? '', u.emailVerified);

  @override
  bool get available => true;
  @override
  AuthUser? get current => _map(_a.currentUser);
  @override
  Stream<AuthUser?> get changes => _a.userChanges().map(_map);

  Never _fail(fb.FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        throw const AuthFailure('auth_err_invalid_email');
      case 'weak-password':
        throw const AuthFailure('auth_err_weak');
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
      case 'user-disabled':
        throw const AuthFailure('auth_err_credentials');
      case 'email-already-in-use':
        throw const AuthFailure('auth_err_exists');
      case 'too-many-requests':
        throw const AuthFailure('auth_err_many');
      case 'network-request-failed':
        throw const AuthFailure('auth_offline');
      default:
        throw const AuthFailure('auth_err_generic');
    }
  }

  @override
  Future<void> signIn(String email, String password) async {
    try {
      await _a.signInWithEmailAndPassword(email: email.trim(), password: password);
    } on fb.FirebaseAuthException catch (e) {
      _fail(e);
    }
  }

  @override
  Future<void> signUp(String email, String password) async {
    try {
      final c = await _a.createUserWithEmailAndPassword(
          email: email.trim(), password: password);
      await c.user?.sendEmailVerification();
    } on fb.FirebaseAuthException catch (e) {
      _fail(e);
    }
  }

  @override
  Future<void> signOut() => _a.signOut();

  @override
  Future<void> sendReset(String email) async {
    try {
      await _a.sendPasswordResetEmail(email: email.trim());
    } on fb.FirebaseAuthException catch (e) {
      // Do not reveal whether the email is registered.
      if (e.code == 'invalid-email' || e.code == 'network-request-failed') _fail(e);
    }
  }

  @override
  Future<void> resendVerification() async {
    try {
      await _a.currentUser?.sendEmailVerification();
    } on fb.FirebaseAuthException catch (e) {
      _fail(e);
    }
  }

  @override
  Future<void> refresh() async {
    await _a.currentUser?.reload();
  }
}
