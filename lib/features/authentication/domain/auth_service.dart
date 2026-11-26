import 'dart:async';

class AuthUser {
  final String uid;
  final String email;
  final bool verified;
  const AuthUser(this.uid, this.email, this.verified);
}

/// Error codes surfaced to the UI as l10n keys (auth_err_*).
class AuthFailure implements Exception {
  final String key;
  const AuthFailure(this.key);
}

abstract class AuthService {
  /// False when the build has no Firebase configuration: the app stays in
  /// guest mode and the UI says so.
  bool get available;
  AuthUser? get current;
  Stream<AuthUser?> get changes;
  Future<void> signIn(String email, String password);
  Future<void> signUp(String email, String password);
  Future<void> signOut();
  Future<void> sendReset(String email);
  Future<void> resendVerification();
  Future<void> refresh();
}

/// Used when Firebase is not configured (and in tests).
class UnavailableAuthService implements AuthService {
  @override
  bool get available => false;
  @override
  AuthUser? get current => null;
  @override
  Stream<AuthUser?> get changes => const Stream.empty();
  @override
  Future<void> signIn(String e, String p) async => throw const AuthFailure('auth_unavailable');
  @override
  Future<void> signUp(String e, String p) async => throw const AuthFailure('auth_unavailable');
  @override
  Future<void> signOut() async {}
  @override
  Future<void> sendReset(String e) async => throw const AuthFailure('auth_unavailable');
  @override
  Future<void> resendVerification() async {}
  @override
  Future<void> refresh() async {}
}
