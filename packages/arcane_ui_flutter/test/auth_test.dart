import 'dart:async';

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:flutter_test/flutter_test.dart';

class _Account implements a.AuthSource {
  @override
  a.AuthState get currentState => const a.AuthState();
  final controller = StreamController<a.AuthState>.broadcast(sync: true);
  @override
  Stream<a.AuthState> get authStateStream => controller.stream;
}

void main() {
  testWidgets('guards rebuild for a same-user change, errors and sign-out', (
    tester,
  ) async {
    final account = _Account();
    addTearDown(account.controller.close);
    await tester.pumpWidget(
      ArcaneApp(
        services: a.PlatformServices(),
        child: a.ArcaneAuthProvider(
          source: account,
          child: a.Collection(
            children: [
              a.AuthGuard(
                loadingIndicator: const a.Text('Wait'),
                child: a.Builder(
                  builder: (c) => a.Text(c.currentUser!.displayName!),
                ),
              ),
              const a.GuestGuard(
                loadingIndicator: a.Text('Pending'),
                child: a.Text('Welcome'),
              ),
              const a.AuthGuard(
                requireAdmin: true,
                child: a.Text('No predicate'),
              ),
              a.AuthGuard(
                requireAdmin: true,
                isAdmin: (user) => user.displayName == 'Lee',
                child: const a.Text('Admin'),
              ),
            ],
          ),
        ),
      ),
    );
    expect(find.text('Wait'), findsOneWidget);
    expect(find.text('Welcome'), findsNothing);
    const user = a.AuthUser(uid: 'id', displayName: 'Sam');
    account.controller.add(const a.AuthState.authenticated(user));
    await tester.pump();
    expect(find.text('Sam'), findsOneWidget);
    expect(find.text('Admin'), findsNothing);
    account.controller.add(
      a.AuthState.authenticated(user.copyWith(displayName: 'Lee')),
    );
    await tester.pump();
    expect(find.text('Lee'), findsOneWidget);
    expect(find.text('Admin'), findsOneWidget);
    expect(find.text('No predicate'), findsNothing);
    account.controller.addError(StateError('private details'));
    await tester.pump();
    expect(find.text('Admin'), findsNothing);
    expect(find.text('Welcome'), findsNothing);
    expect(find.textContaining('private details'), findsNothing);
    account.controller.add(const a.AuthState.unauthenticated());
    await tester.pump();
    expect(find.text('Lee'), findsNothing);
    expect(find.text('Welcome'), findsOneWidget);
  });
}
