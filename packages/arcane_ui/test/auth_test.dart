import 'dart:async';

import 'package:arcane_ui/arcane_ui.dart';
import 'package:test/test.dart';

class _Source implements AuthSource {
  @override
  AuthState currentState = const AuthState();
  final events = StreamController<AuthState>.broadcast(sync: true);
  @override
  Stream<AuthState> get authStateStream => events.stream;
  void emit(AuthState next) => events.add(currentState = next);
}

void main() {
  const profile = AuthUser(uid: 'one', displayName: 'Alex');
  const signedIn = AuthState.authenticated(profile);
  const guest = AuthState.unauthenticated();

  test('only a resolved signed-in state exposes a profile', () {
    expect(
      const AuthState(status: AuthStatus.authenticated).isAuthenticated,
      isFalse,
    );
    expect(signedIn.copyWith(status: AuthStatus.loading).user, isNull);
    expect(signedIn.copyWith(status: AuthStatus.unauthenticated).user, isNull);
    expect(profile.copyWith(displayName: 'Sam').displayName, 'Sam');
    expect(profile.toString(), isNot(contains('Alex')));
    expect(const AuthState.withError('raw').toString(), isNot(contains('raw')));
  });

  late _Source source;
  late MemoryHistory history;
  late Router<String> router;
  late List<String> routes;
  late StateBinding binding;
  late BuildContext context;
  late InheritedWidget scope;
  ArcaneAuthProvider provider(_Source source) => ArcaneAuthProvider(
    source: source,
    router: router,
    redirectOnLogin: '/home',
    redirectOnLogout: '/bye',
    child: const Text('Test'),
  );

  setUp(() {
    history = MemoryHistory(Uri.parse('/start'));
    routes = [];
    router = Router<String>(
      history: history,
      initial: '/start',
      parse: (uri) => uri.path == '/missing' ? null : uri.toString(),
      encode: Uri.parse,
      guard: (s) => s != '/denied',
      onChanged: routes.add,
    );
    source = _Source();
    context = BuildContext(
      (type) => type == scope.runtimeType ? scope : null,
      services: PlatformServices(),
      confirm: (_, _) async => false,
      notify: (_) {},
    );
    binding = StateBinding(provider(source), context, (change) => change());
    scope = binding.build() as InheritedWidget;
  });

  test(
    'same-turn profile refresh retains the pending login redirect',
    () async {
      source.emit(guest);
      source.emit(signedIn);
      source.emit(
        AuthState.authenticated(profile.copyWith(displayName: 'Taylor')),
      );
      await pumpEventQueue();
      expect(routes, ['/home']);
    },
  );

  tearDown(() async {
    if (binding.state.mounted) binding.dispose();
    await source.events.close();
    router.dispose();
    history.dispose();
  });

  test(
    'replacement uses parser, guard and notification without growing history',
    () {
      for (final path in [
        'relative',
        '//example.org',
        'https://example.org',
        '/missing',
        '/denied',
      ]) {
        expect(router.replaceLocation(Uri.parse(path)), isFalse);
      }
      expect(router.replaceLocation(Uri.parse('/next?q=1')), isTrue);
      expect(routes, ['/next?q=1']);
      expect(history.snapshot(), routes);
      expect(router.current, routes.single);
    },
  );

  test(
    'initial resolution and same-user refresh do not trigger login',
    () async {
      source.emit(signedIn);
      scope = binding.build() as InheritedWidget;
      expect(context.uid, profile.uid);
      source.emit(
        AuthState.authenticated(profile.copyWith(displayName: 'Sam')),
      );
      final next = binding.build() as InheritedWidget;
      expect(next.updateShouldNotify(scope), isTrue);
      scope = next;
      expect(context.currentUser?.displayName, 'Sam');
      await pumpEventQueue();
      expect(routes, isEmpty);
      source.emit(const AuthState.loading());
      source.emit(guest);
      await pumpEventQueue();
      source.emit(const AuthState.loading());
      source.emit(signedIn);
      await pumpEventQueue();
      expect(routes, ['/bye', '/home']);
      expect(history.snapshot(), ['/home']);
    },
  );

  test(
    'stale redirects cannot override newer state, navigation or disposal',
    () async {
      source.emit(guest);
      source.emit(signedIn);
      source.emit(const AuthState.loading());
      await pumpEventQueue();
      expect(routes, isEmpty);
      source.emit(guest);
      router.go('/other');
      await pumpEventQueue();
      source.emit(signedIn);
      binding.dispose();
      await pumpEventQueue();
      expect(source.events.hasListener, isFalse);
      expect(routes, ['/other']);
    },
  );

  test(
    'replacing the source unsubscribes and resets the initial state',
    () async {
      final other = _Source()..currentState = signedIn;
      addTearDown(other.events.close);
      source.emit(guest);
      binding.update(provider(other));
      scope = binding.build() as InheritedWidget;
      expect(context.isAuthenticated, isTrue);
      expect(source.events.hasListener, isFalse);
      other.events.addError(StateError('raw'));
      scope = binding.build() as InheritedWidget;
      expect(context.authState.hasError, isTrue);
      expect(context.authState.error, 'Account unavailable');
      expect(context.uid, isNull);
      await pumpEventQueue();
      expect(routes, isEmpty);
    },
  );

  test('denied branches redirect once and cancel when removed', () async {
    source.emit(guest);
    scope = binding.build() as InheritedWidget;
    final denied = const AuthGuard(
      child: Text('Members'),
    ).build(context) as StatefulWidget;
    final guard = StateBinding(denied, context, (change) => change());
    guard.build();
    guard.dispose();
    await pumpEventQueue();
    expect(routes, isEmpty);
    final next = StateBinding(denied, context, (change) => change());
    next.build();
    next.build();
    await pumpEventQueue();
    next.build();
    await pumpEventQueue();
    expect(routes, ['/login']);
    next.dispose();
  });
}
