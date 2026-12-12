import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';

import 'dart:developer' as developer;
import 'package:http/http.dart' as http;

import 'auth_state.dart';

extension type _FirebaseNamespace._(JSObject _) implements JSObject {
  external _FirebaseAuth auth();
}

extension type _FirebaseAuth._(JSObject _) implements JSObject {
  external _FirebaseUser? get currentUser;
  external JSPromise<_UserCredential> signInWithPopup(_AuthProvider provider);
  external JSPromise<_UserCredential> signInWithEmailAndPassword(
    String email,
    String password,
  );
  external JSPromise<_UserCredential> createUserWithEmailAndPassword(
    String email,
    String password,
  );
  external JSPromise<JSAny?> signOut();
  external JSPromise<JSAny?> sendPasswordResetEmail(String email);
  external void onAuthStateChanged(JSFunction callback);
}

extension type _FirebaseUser._(JSObject _) implements JSObject {
  external String get uid;
  external String? get email;
  external String? get displayName;
  external String? get photoURL;
  external bool get isAnonymous;
  external bool get emailVerified;
  external JSPromise<JSString> getIdToken([bool? forceRefresh]);
  external JSPromise<JSAny?> updateProfile(_ProfileUpdate profile);
}

extension type _ProfileUpdate._(JSObject _) implements JSObject {
  external factory _ProfileUpdate({String? displayName});
}

extension type _UserCredential._(JSObject _) implements JSObject {
  external _FirebaseUser? get user;
}

extension type _AuthProvider._(JSObject _) implements JSObject {}

@JS('firebase')
external _FirebaseNamespace get _firebase;

@JS('firebase.auth.GithubAuthProvider')
extension type _GithubAuthProvider._(JSObject _) implements _AuthProvider {
  external factory _GithubAuthProvider();
}

@JS('firebase.auth.GoogleAuthProvider')
extension type _GoogleAuthProvider._(JSObject _) implements _AuthProvider {
  external factory _GoogleAuthProvider();
}

@JS('firebase.auth.OAuthProvider')
extension type _OAuthProvider._(JSObject _) implements _AuthProvider {
  external factory _OAuthProvider(String providerId);
}

/// Firebase authentication service for Jaspr web applications.
class JasprAuthService {
  static JasprAuthService? _instance;

  static JasprAuthService get instance => _instance ??= JasprAuthService._();

  final StreamController<AuthState> _stateController =
      StreamController<AuthState>.broadcast();

  AuthState _currentState = const AuthState();

  String? _serverApiUrl;

  JasprAuthService._();

  Stream<AuthState> get authStateStream => _stateController.stream;

  AuthState get currentState => _currentState;

  AuthUser? get currentUser => _currentState.user;

  bool get isAuthenticated => _currentState.isAuthenticated;

  void initialize({String? serverApiUrl}) {
    _serverApiUrl = serverApiUrl;
    developer.log(
      'JasprAuthService initializing...',
      name: 'ArcaneAuth',
      level: 500,
    );

    void callback(JSAny? user) {
      _handleAuthStateChange(user as _FirebaseUser?);
    }

    _firebase.auth().onAuthStateChanged(callback.toJS);
    developer.log(
      'JasprAuthService initialized',
      name: 'ArcaneAuth',
      level: 800,
    );
  }

  Future<void> _handleAuthStateChange(_FirebaseUser? firebaseUser) async {
    if (firebaseUser != null) {
      developer.log(
        'Auth state changed: user signed in (${firebaseUser.uid})',
        name: 'ArcaneAuth',
        level: 500,
      );

      final JSString jsToken = await firebaseUser.getIdToken().toDart;
      final String idToken = jsToken.toDart;

      final AuthUser authUser = AuthUser(
        uid: firebaseUser.uid,
        email: firebaseUser.email,
        displayName: firebaseUser.displayName,
        photoURL: firebaseUser.photoURL,
        idToken: idToken,
        isAnonymous: firebaseUser.isAnonymous,
        emailVerified: firebaseUser.emailVerified,
      );

      if (_serverApiUrl != null) {
        await _syncUserToServer(authUser, idToken);
      }

      _updateState(AuthState.authenticated(authUser));
    } else {
      developer.log(
        'Auth state changed: user signed out',
        name: 'ArcaneAuth',
        level: 500,
      );
      _updateState(const AuthState.unauthenticated());
    }
  }

  void _updateState(AuthState newState) {
    _currentState = newState;
    _stateController.add(newState);
  }

  Future<void> signInWithGitHub() async {
    _updateState(const AuthState.loading());
    try {
      developer.log(
        'Signing in with GitHub...',
        name: 'ArcaneAuth',
        level: 500,
      );

      final _GithubAuthProvider provider = _GithubAuthProvider();

      await _firebase.auth().signInWithPopup(provider).toDart;
    } catch (e) {
      developer.log(
        'GitHub sign-in failed: $e',
        name: 'ArcaneAuth',
        level: 1000,
      );
      _updateState(AuthState.withError(_parseFirebaseError(e)));
    }
  }

  Future<void> signInWithGoogle() async {
    _updateState(const AuthState.loading());
    try {
      developer.log(
        'Signing in with Google...',
        name: 'ArcaneAuth',
        level: 500,
      );

      final _GoogleAuthProvider provider = _GoogleAuthProvider();

      await _firebase.auth().signInWithPopup(provider).toDart;
    } catch (e) {
      developer.log(
        'Google sign-in failed: $e',
        name: 'ArcaneAuth',
        level: 1000,
      );
      _updateState(AuthState.withError(_parseFirebaseError(e)));
    }
  }

  Future<void> signInWithApple() async {
    _updateState(const AuthState.loading());
    try {
      developer.log('Signing in with Apple...', name: 'ArcaneAuth', level: 500);
      final _OAuthProvider provider = _OAuthProvider('apple.com');
      await _firebase.auth().signInWithPopup(provider).toDart;
    } catch (e) {
      developer.log(
        'Apple sign-in failed: $e',
        name: 'ArcaneAuth',
        level: 1000,
      );
      _updateState(AuthState.withError(_parseFirebaseError(e)));
    }
  }

  Future<void> signInWithEmail(String email, String password) async {
    _updateState(const AuthState.loading());
    try {
      developer.log('Signing in with email...', name: 'ArcaneAuth', level: 500);
      await _firebase.auth().signInWithEmailAndPassword(email, password).toDart;
    } catch (e) {
      developer.log(
        'Email sign-in failed: $e',
        name: 'ArcaneAuth',
        level: 1000,
      );
      _updateState(AuthState.withError(_parseFirebaseError(e)));
    }
  }

  Future<void> registerWithEmail(
    String email,
    String password,
    String displayName,
  ) async {
    _updateState(const AuthState.loading());
    try {
      developer.log(
        'Registering with email...',
        name: 'ArcaneAuth',
        level: 500,
      );
      final _UserCredential credential = await _firebase
          .auth()
          .createUserWithEmailAndPassword(email, password)
          .toDart;

      if (credential.user != null) {
        await credential.user!
            .updateProfile(_ProfileUpdate(displayName: displayName))
            .toDart;
      }
    } catch (e) {
      developer.log(
        'Email registration failed: $e',
        name: 'ArcaneAuth',
        level: 1000,
      );
      _updateState(AuthState.withError(_parseFirebaseError(e)));
    }
  }

  Future<void> sendPasswordResetEmail(String email) async {
    try {
      developer.log(
        'Sending password reset email...',
        name: 'ArcaneAuth',
        level: 500,
      );
      await _firebase.auth().sendPasswordResetEmail(email).toDart;
      developer.log(
        'Password reset email sent',
        name: 'ArcaneAuth',
        level: 800,
      );
    } catch (e) {
      developer.log(
        'Password reset failed: $e',
        name: 'ArcaneAuth',
        level: 1000,
      );
      throw _parseFirebaseError(e);
    }
  }

  Future<void> signOut() async {
    try {
      developer.log('Signing out...', name: 'ArcaneAuth', level: 500);
      await _firebase.auth().signOut().toDart;
    } catch (e) {
      developer.log('Sign out failed: $e', name: 'ArcaneAuth', level: 1000);
      _updateState(AuthState.withError(_parseFirebaseError(e)));
    }
  }

  Future<String?> refreshToken() async {
    final _FirebaseUser? user = _firebase.auth().currentUser;
    if (user == null) return null;

    try {
      final JSString jsToken = await user.getIdToken(true).toDart;
      final String token = jsToken.toDart;
      _currentState = _currentState.copyWith(
        user: _currentState.user?.copyWith(idToken: token),
      );
      return token;
    } catch (e) {
      developer.log(
        'Token refresh failed: $e',
        name: 'ArcaneAuth',
        level: 1000,
      );
      return null;
    }
  }

  Future<void> _syncUserToServer(AuthUser user, String idToken) async {
    if (_serverApiUrl == null) return;

    try {
      developer.log(
        'Syncing user to server...',
        name: 'ArcaneAuth',
        level: 500,
      );
      final http.Response response = await http.post(
        Uri.parse('$_serverApiUrl/api/auth/sync'),
        headers: <String, String>{
          'Authorization': 'Bearer $idToken',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(<String, dynamic>{
          'uid': user.uid,
          'email': user.email,
          'displayName': user.displayName,
          'photoURL': user.photoURL,
        }),
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data =
            jsonDecode(response.body) as Map<String, dynamic>;
        if (data['created'] == true) {
          developer.log(
            'New user created on server: ${user.uid}',
            name: 'ArcaneAuth',
            level: 800,
          );
        } else {
          developer.log(
            'User synced to server: ${user.uid}',
            name: 'ArcaneAuth',
            level: 500,
          );
        }
      } else {
        developer.log(
          'Failed to sync user to server: ${response.statusCode}',
          name: 'ArcaneAuth',
          level: 900,
        );
      }
    } catch (e) {
      developer.log(
        'Failed to sync user to server: $e',
        name: 'ArcaneAuth',
        level: 900,
      );
    }
  }

  Future<bool> deleteAccount() async {
    if (_serverApiUrl == null) {
      developer.log(
        'Cannot delete account: server API URL not configured',
        name: 'ArcaneAuth',
        level: 900,
      );
      return false;
    }

    final _FirebaseUser? user = _firebase.auth().currentUser;
    if (user == null) {
      developer.log(
        'Cannot delete account: no user signed in',
        name: 'ArcaneAuth',
        level: 900,
      );
      return false;
    }

    try {
      developer.log(
        'Deleting account from server...',
        name: 'ArcaneAuth',
        level: 500,
      );

      final JSString jsToken = await user.getIdToken(true).toDart;
      final String idToken = jsToken.toDart;

      final http.Response response = await http.delete(
        Uri.parse('$_serverApiUrl/api/auth/delete'),
        headers: <String, String>{
          'Authorization': 'Bearer $idToken',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        developer.log(
          'Account deleted from server',
          name: 'ArcaneAuth',
          level: 800,
        );
        await signOut();
        return true;
      } else {
        developer.log(
          'Failed to delete account: ${response.statusCode}',
          name: 'ArcaneAuth',
          level: 900,
        );
        return false;
      }
    } catch (e) {
      developer.log(
        'Failed to delete account: $e',
        name: 'ArcaneAuth',
        level: 1000,
      );
      return false;
    }
  }

  String _parseFirebaseError(Object error) {
    final String errorString = error.toString();

    if (errorString.contains('auth/user-not-found')) {
      return 'No account found with this email address.';
    }
    if (errorString.contains('auth/wrong-password')) {
      return 'Incorrect password. Please try again.';
    }
    if (errorString.contains('auth/email-already-in-use')) {
      return 'An account already exists with this email address.';
    }
    if (errorString.contains('auth/weak-password')) {
      return 'Password is too weak. Please use a stronger password.';
    }
    if (errorString.contains('auth/invalid-email')) {
      return 'Please enter a valid email address.';
    }
    if (errorString.contains('auth/popup-closed-by-user')) {
      return 'Sign-in was cancelled.';
    }
    if (errorString.contains('auth/cancelled-popup-request')) {
      return 'Sign-in was cancelled.';
    }
    if (errorString.contains('auth/popup-blocked')) {
      return 'Pop-up was blocked. Please allow pop-ups for this site.';
    }
    if (errorString.contains('auth/network-request-failed')) {
      return 'Network error. Please check your connection.';
    }
    if (errorString.contains('auth/too-many-requests')) {
      return 'Too many attempts. Please try again later.';
    }
    if (errorString.contains('auth/invalid-credential')) {
      return 'Invalid credentials. Please try again.';
    }

    return 'An error occurred. Please try again.';
  }

  void dispose() {
    _stateController.close();
  }
}
