import 'dart:async';

import 'package:arcane_ui/src/indicators.dart';
import 'package:arcane_ui/src/navigation.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/widgets.dart';

enum AuthStatus { unknown, authenticated, unauthenticated, loading, error }

enum AuthMethod { email, github, google, apple, anonymous }

/// Profile data for rendering. Credentials stay in the host.
final class AuthUser {
  final String uid;
  final String? email, displayName, photoURL;
  final bool isAnonymous, emailVerified;

  const AuthUser({
    required this.uid,
    this.email,
    this.displayName,
    this.photoURL,
    this.isAnonymous = false,
    this.emailVerified = false,
  });

  AuthUser copyWith({
    String? uid,
    String? email,
    String? displayName,
    String? photoURL,
    bool? isAnonymous,
    bool? emailVerified,
  }) => AuthUser(
    uid: uid ?? this.uid,
    email: email ?? this.email,
    displayName: displayName ?? this.displayName,
    photoURL: photoURL ?? this.photoURL,
    isAnonymous: isAnonymous ?? this.isAnonymous,
    emailVerified: emailVerified ?? this.emailVerified,
  );
}

final class AuthState {
  final AuthStatus status;
  final AuthUser? user;
  final String? error;

  const AuthState({
    this.status = AuthStatus.unknown,
    AuthUser? user,
    String? error,
  }) : user = status == AuthStatus.authenticated ? user : null,
       error = status == AuthStatus.error ? error : null;
  const AuthState.loading() : this(status: AuthStatus.loading);
  const AuthState.authenticated(AuthUser authenticatedUser)
    : this(status: AuthStatus.authenticated, user: authenticatedUser);
  const AuthState.unauthenticated() : this(status: AuthStatus.unauthenticated);
  const AuthState.withError(String errorMessage)
    : this(status: AuthStatus.error, error: errorMessage);

  bool get isAuthenticated =>
      status == AuthStatus.authenticated && user != null;
  bool get isLoading => status == AuthStatus.loading;
  bool get hasError => status == AuthStatus.error;
  bool get isUnknown => status == AuthStatus.unknown;

  AuthState copyWith({AuthStatus? status, AuthUser? user, String? error}) =>
      AuthState(
        status: status ?? this.status,
        user: user ?? this.user,
        error: error ?? this.error,
      );
}

/// Supply one instance per application or server request. Host SDK operations
/// and storage remain outside the portable UI.
abstract interface class AuthSource {
  AuthState get currentState;
  Stream<AuthState> get authStateStream;
}

class ArcaneAuthProvider extends StatefulWidget {
  final AuthSource source;
  final Widget child;
  final ValueChanged<AuthState>? onAuthStateChanged;
  final RouteRedirector? router;
  final String? redirectOnLogin, redirectOnLogout;
  const ArcaneAuthProvider({
    required this.source,
    required this.child,
    this.onAuthStateChanged,
    this.router,
    this.redirectOnLogin,
    this.redirectOnLogout,
    super.key,
  });

  @override
  State<ArcaneAuthProvider> createState() => _AuthProviderState();
}

class _AuthProviderState extends State<ArcaneAuthProvider> {
  StreamSubscription<AuthState>? _subscription;
  late AuthState _value;
  bool? _signedIn;
  int _revision = 0, _transition = 0;

  @override
  void initState() {
    super.initState();
    _bind();
  }

  @override
  void didUpdateWidget(ArcaneAuthProvider oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.source, widget.source)) _bind();
  }

  bool? _resolved(AuthState state) => state.isAuthenticated
      ? true
      : state.status == AuthStatus.unauthenticated
      ? false
      : null;

  void _bind() {
    _revision++;
    _transition++;
    _subscription?.cancel();
    final source = widget.source;
    _value = source.currentState;
    _signedIn = _resolved(_value);
    if (context.isServer) return;
    _subscription = source.authStateStream.listen(
      _receive,
      onError: (Object _) =>
          _receive(const AuthState.withError('Account unavailable')),
    );
  }

  void _receive(AuthState next) {
    if (!mounted) return;
    final previous = _signedIn;
    final resolved = _resolved(next);
    setState(() {
      // A profile refresh can arrive in the same turn as sign-in. It must
      // invalidate old guard decisions without dropping the login redirect.
      if (resolved != _resolved(_value) || next.user?.uid != _value.user?.uid) {
        _transition++;
      }
      _value = next;
      _signedIn = resolved ?? previous;
      _revision++;
    });
    if (previous != null && resolved != null && previous != resolved) {
      final path = resolved ? widget.redirectOnLogin : widget.redirectOnLogout;
      if (path != null) {
        final transition = _transition;
        _redirect(
          path,
          () =>
              transition == _transition &&
              path ==
                  (resolved ? widget.redirectOnLogin : widget.redirectOnLogout),
        );
      }
    }
    widget.onAuthStateChanged?.call(next);
  }

  void _redirect(String path, bool Function() current) {
    final router = widget.router;
    if (router == null || context.isServer) return;
    final target = Uri.tryParse(path);
    if (target == null ||
        target.hasScheme ||
        target.hasAuthority ||
        !target.hasAbsolutePath) {
      return;
    }
    final origin = router.location;
    if (target == origin) return;
    scheduleMicrotask(() {
      if (mounted &&
          identical(router, widget.router) &&
          router.location == origin &&
          current()) {
        router.replaceLocation(target);
      }
    });
  }

  @override
  Widget build(BuildContext context) => _AuthScope(
    owner: this,
    value: _value,
    revision: _revision,
    router: widget.router,
    child: widget.child,
  );

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}

class _AuthScope extends InheritedWidget {
  final _AuthProviderState owner;
  final AuthState value;
  final int revision;
  final RouteRedirector? router;

  const _AuthScope({
    required this.owner,
    required this.value,
    required this.revision,
    required this.router,
    required super.child,
  });

  @override
  bool updateShouldNotify(_AuthScope oldWidget) =>
      oldWidget.revision != revision || !identical(oldWidget.router, router);
}

extension AuthContextExtension on BuildContext {
  AuthState get authState =>
      dependOnInheritedWidgetOfExactType<_AuthScope>()?.value ??
      const AuthState();
  AuthUser? get currentUser => authState.user;
  bool get isAuthenticated => authState.isAuthenticated;
  bool get isAuthLoading => authState.isLoading;
  String? get uid => currentUser?.uid;
}

/// UI visibility only. The application must authorize data access separately.
class AuthGuard extends StatelessWidget {
  final Widget child;
  final Widget? loadingIndicator;
  final String redirectTo;
  final bool requireAdmin;
  final bool Function(AuthUser user)? isAdmin;

  const AuthGuard({
    required this.child,
    this.loadingIndicator,
    this.redirectTo = '/login',
    this.requireAdmin = false,
    this.isAdmin,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final user = context.currentUser;
    return _guard(
      context,
      child,
      loadingIndicator,
      redirectTo,
      user != null && (!requireAdmin || (isAdmin?.call(user) ?? false)),
    );
  }
}

class GuestGuard extends StatelessWidget {
  final Widget child;
  final Widget? loadingIndicator;
  final String redirectTo;
  const GuestGuard({
    required this.child,
    this.loadingIndicator,
    this.redirectTo = '/dashboard',
    super.key,
  });

  @override
  Widget build(BuildContext context) => _guard(
    context,
    child,
    loadingIndicator,
    redirectTo,
    context.authState.status == AuthStatus.unauthenticated,
  );
}

Widget _guard(
  BuildContext context,
  Widget child,
  Widget? loading,
  String path,
  bool allowed,
) {
  if (allowed) return child;
  final scope = context.dependOnInheritedWidgetOfExactType<_AuthScope>();
  final state = context.authState;
  if (state.isUnknown || state.isLoading) {
    return loading ?? const ArcaneLoadingSpinner(label: 'Checking account');
  }
  if (state.hasError ||
      (state.status == AuthStatus.authenticated && !state.isAuthenticated)) {
    return const Text('Account unavailable');
  }
  return _Denied(scope!, path, loading ?? const Text('Access restricted'));
}

// Tie the queued change to the lifetime of this particular denied branch.
class _Denied extends StatefulWidget {
  final _AuthScope scope;
  final String path;
  final Widget fallback;
  const _Denied(this.scope, this.path, this.fallback);
  @override
  State<_Denied> createState() => _DeniedState();
}

class _DeniedState extends State<_Denied> {
  Object? _last;
  @override
  Widget build(BuildContext context) {
    final scope = widget.scope;
    final key = (
      scope.owner,
      scope.revision,
      scope.router,
      scope.router?.location,
      widget.path,
    );
    if (!context.isServer && _last != key) {
      _last = key;
      scope.owner._redirect(
        widget.path,
        () =>
            mounted && _last == key && scope.revision == scope.owner._revision,
      );
    }
    return widget.fallback;
  }
}
